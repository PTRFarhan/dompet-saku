import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../agent/agent.dart';
import '../format.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/common.dart';

enum _Jenis { pengguna, ai, langkah, usulan, sistem, galat }

class _Item {
  final _Jenis jenis;
  final String teks;
  _Item(this.jenis, this.teks);
}

class AsistenPage extends StatefulWidget {
  final Prefs prefs;
  const AsistenPage({super.key, required this.prefs});

  @override
  State<AsistenPage> createState() => _AsistenPageState();
}

class _AsistenPageState extends State<AsistenPage> {
  DompetAgent? _agent;
  final _items = <_Item>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _sibuk = false;

  static const _saran = [
    'Ringkas pengeluaranku bulan ini',
    'Kenapa aku boros minggu ini?',
    'Analisis dan atur anggaran per kategori',
    'Transaksi terbesarku bulan ini apa saja?',
    'Tabunganku masih kurang berapa?',
    'Cara mengaktifkan catat otomatis?',
  ];

  DompetAgent get agent => _agent ??= DompetAgent(
        namaPengguna: widget.prefs.name,
        onLangkah: (l) => _tambah(_Item(_Jenis.langkah, l)),
        onUsulan: (id) => _tambah(_Item(_Jenis.usulan, id)),
      );

  void _tambah(_Item i) {
    if (!mounted) return;
    setState(() => _items.add(i));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 200,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _kirim(String teks, {bool sistem = false}) async {
    final t = teks.trim();
    if (t.isEmpty || _sibuk) return;
    _input.clear();
    _tambah(_Item(sistem ? _Jenis.sistem : _Jenis.pengguna, t));
    setState(() => _sibuk = true);
    try {
      final jawab = await agent.kirim(sistem ? '[Pesan sistem] $t' : t);
      _tambah(_Item(_Jenis.ai, jawab.isEmpty ? '(tidak ada jawaban)' : jawab));
    } catch (e) {
      _tambah(_Item(_Jenis.galat, _pesanGalat(e)));
    } finally {
      if (mounted) setState(() => _sibuk = false);
    }
  }

  String _pesanGalat(Object e) {
    final m = e.toString();
    final l = m.toLowerCase();
    if (l.contains('high demand') || l.contains('unavailable') || l.contains('503') ||
        l.contains('500') || l.contains('deadline') || l.contains('timeout')) {
      return 'Server Gemini sedang sibuk (layanan gratis sering penuh di jam ramai). '
          'Sudah dicoba beberapa kali dengan dua model. Tunggu sebentar lalu kirim ulang.';
    }
    if (l.contains('quota') || l.contains('429') || l.contains('resource_exhausted')) {
      return 'Kuota gratis Gemini sedang habis. Coba lagi beberapa menit lagi.';
    }
    if (l.contains('firebasevertexai') || l.contains('ai logic') || l.contains('api has not been used') ||
        l.contains('permission_denied') || l.contains('403')) {
      return 'Firebase AI Logic belum aktif. Buka Firebase Console > AI services > AI Logic, '
          'pilih Gemini Developer API, lalu coba lagi.';
    }
    if (l.contains('network') || l.contains('socket') || l.contains('failed host lookup')) {
      return 'Tidak ada koneksi internet.';
    }
    return 'Asisten gagal menjawab: $m';
  }

  Future<void> _jawabUsulan(String id, bool setuju) async {
    await Repo.usulanCol.doc(id).update({
      'status': setuju ? 'disetujui' : 'ditolak',
      'decidedAt': FieldValue.serverTimestamp(),
    });
    await _kirim(
      setuju
          ? 'Pengguna menekan SETUJU untuk usulan $id. Panggil terapkan untuk id ini, lalu laporkan hasilnya.'
          : 'Pengguna menekan TOLAK untuk usulan $id. Jangan ubah anggaran. Tanggapi singkat.',
      sistem: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 12, 8),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Asisten', style: tTitle.copyWith(fontSize: 26, letterSpacing: -0.6)),
              const SizedBox(height: 2),
              Text('Tanya soal uang masuk, uang keluar, anggaran, atau cara pakai aplikasi.',
                  style: tBody.copyWith(color: C.muted, fontSize: 13)),
            ]),
          ),
          if (_items.isNotEmpty)
            IconButton(
              tooltip: 'Percakapan baru',
              onPressed: _sibuk
                  ? null
                  : () => setState(() {
                        _items.clear();
                        _agent = null;
                      }),
              icon: const Icon(Icons.refresh, color: C.muted),
            ),
        ]),
      ),
      Expanded(
        child: _items.isEmpty
            ? _Kosong(onPilih: _kirim, saran: _saran)
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                itemCount: _items.length + (_sibuk ? 1 : 0),
                itemBuilder: (c, i) {
                  if (i == _items.length) return const _Mengetik();
                  final it = _items[i];
                  switch (it.jenis) {
                    case _Jenis.pengguna:
                      return _Gelembung(teks: it.teks, kanan: true);
                    case _Jenis.ai:
                      return _Gelembung(teks: it.teks, kanan: false);
                    case _Jenis.langkah:
                      return _Langkah(teks: it.teks);
                    case _Jenis.sistem:
                      return _Catatan(teks: it.teks.contains('SETUJU')
                          ? 'Kamu menyetujui usulan'
                          : 'Kamu menolak usulan');
                    case _Jenis.galat:
                      return _Catatan(teks: it.teks, galat: true);
                    case _Jenis.usulan:
                      return _KartuUsulan(
                        id: it.teks,
                        sibuk: _sibuk,
                        onJawab: (setuju) => _jawabUsulan(it.teks, setuju),
                      );
                  }
                },
              ),
      ),
      Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: const BoxDecoration(
          color: C.paper,
          border: Border(top: BorderSide(color: C.line)),
        ),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _input,
              minLines: 1,
              maxLines: 4,
              textInputAction: TextInputAction.send,
              onSubmitted: (v) => _kirim(v),
              style: tBody.copyWith(fontSize: 15),
              cursorColor: C.ink,
              decoration: InputDecoration(
                hintText: 'Tulis pertanyaan...',
                hintStyle: tBody.copyWith(color: C.muted),
                isDense: true,
                filled: true,
                fillColor: C.card,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: C.line)),
                focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: const BorderSide(color: C.ink)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: _sibuk ? C.line : C.ink,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _sibuk ? null : () => _kirim(_input.text),
              child: const Padding(
                padding: EdgeInsets.all(12),
                child: Icon(Icons.arrow_upward, color: Colors.white, size: 20),
              ),
            ),
          ),
        ]),
      ),
    ]);
  }
}

class _Kosong extends StatelessWidget {
  final void Function(String) onPilih;
  final List<String> saran;
  const _Kosong({required this.onPilih, required this.saran});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Label('Cara kerja asisten'),
            const SizedBox(height: 8),
            Text(
              'Asisten membaca data transaksimu lewat alat yang sudah ditentukan, '
              'lalu menjawab dari angka yang sebenarnya. Setiap langkah yang dipilih asisten '
              'ditampilkan di percakapan.\n\n'
              'Asisten bisa mengusulkan perubahan anggaran per kategori, tetapi tidak bisa '
              'mengubah apa pun sebelum kamu menekan Setuju.',
              style: tBody.copyWith(fontSize: 13.5, color: C.inkSoft),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        const Label('Coba tanyakan'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in saran) Pill(text: s, selected: false, onTap: () => onPilih(s)),
        ]),
      ],
    );
  }
}

class _Gelembung extends StatelessWidget {
  final String teks;
  final bool kanan;
  const _Gelembung({required this.teks, required this.kanan});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: kanan ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.82),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: kanan ? C.ink : C.card,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(kanan ? 14 : 4),
            bottomRight: Radius.circular(kanan ? 4 : 14),
          ),
          border: kanan ? null : Border.all(color: C.line),
        ),
        child: SelectableText(
          teks,
          style: tBody.copyWith(color: kanan ? Colors.white : C.ink, fontSize: 14.5),
        ),
      ),
    );
  }
}

class _Langkah extends StatelessWidget {
  final String teks;
  const _Langkah({required this.teks});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(children: [
        const Icon(Icons.subdirectory_arrow_right, size: 14, color: C.muted),
        const SizedBox(width: 4),
        Flexible(
          child: Text(teks.startsWith('server') ? teks : 'Agen menjalankan $teks',
              style: const TextStyle(
                  fontFamily: 'monospace', fontSize: 11.5, color: C.muted)),
        ),
      ]),
    );
  }
}

class _Catatan extends StatelessWidget {
  final String teks;
  final bool galat;
  const _Catatan({required this.teks, this.galat = false});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: (galat ? C.out : C.ink).withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(teks,
            textAlign: TextAlign.center,
            style: tBody.copyWith(fontSize: 12.5, color: galat ? C.out : C.inkSoft)),
      ),
    );
  }
}

class _Mengetik extends StatelessWidget {
  const _Mengetik();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(children: [
        const SizedBox(
            width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: C.muted)),
        const SizedBox(width: 8),
        Text('Asisten sedang berpikir...', style: tBody.copyWith(color: C.muted, fontSize: 13)),
      ]),
    );
  }
}

/// Kartu usulan perubahan anggaran. Statusnya dibaca langsung dari Firestore.
class _KartuUsulan extends StatelessWidget {
  final String id;
  final bool sibuk;
  final void Function(bool setuju) onJawab;
  const _KartuUsulan({required this.id, required this.sibuk, required this.onJawab});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: Repo.usulanCol.doc(id).snapshots(),
      builder: (context, s) {
        final d = s.data?.data();
        if (d == null) return const SizedBox.shrink();
        final status = (d['status'] ?? 'menunggu').toString();
        final perubahan = (d['perubahan'] as List?) ?? const [];
        final (warna, label) = switch (status) {
          'disetujui' => (C.inc, 'Disetujui, sedang diterapkan'),
          'diterapkan' => (C.inc, 'Sudah diterapkan'),
          'ditolak' => (C.out, 'Ditolak'),
          _ => (C.warn, 'Menunggu persetujuanmu'),
        };
        return Container(
          margin: const EdgeInsets.symmetric(vertical: 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: C.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: warna.withValues(alpha: 0.5), width: 1.4),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Icon(Icons.rule, size: 18, color: C.ink),
              const SizedBox(width: 6),
              const Expanded(
                child: Text('Usulan anggaran per kategori',
                    style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w700, color: C.ink)),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: warna.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(label,
                    style: TextStyle(
                        fontFamily: kFont, fontSize: 11, fontWeight: FontWeight.w700, color: warna)),
              ),
            ]),
            if ((d['alasan'] ?? '').toString().isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(d['alasan'].toString(), style: tBody.copyWith(fontSize: 13, color: C.inkSoft)),
            ],
            const SizedBox(height: 10),
            for (final e in perubahan)
              if (e is Map)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(children: [
                    Expanded(child: Text('${e['kategori']}', style: tBody.copyWith(fontSize: 13.5))),
                    Text(
                      (e['lama'] ?? 0) == 0 ? 'baru' : rp((e['lama'] as num)),
                      style: numStyle(12.5, color: C.muted, weight: FontWeight.w500),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.arrow_forward, size: 14, color: C.muted),
                    ),
                    Text(rp((e['baru'] as num? ?? 0)), style: numStyle(13.5)),
                  ]),
                ),
            if (status == 'menunggu') ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: C.out,
                      side: const BorderSide(color: C.line),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: sibuk ? null : () => onJawab(false),
                    child: const Text('Tolak', style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: C.inc,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: sibuk ? null : () => onJawab(true),
                    child: const Text('Setuju', style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            ],
          ]),
        );
      },
    );
  }
}
