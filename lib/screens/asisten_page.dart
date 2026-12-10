import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart' hide Field;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../agent/agent.dart';
import '../format.dart';
import '../models.dart';
import '../native.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'tx_form.dart';

enum _Jenis { pengguna, ai, langkah, usulan, txTercatat, draftStruk, aturanNotif, sistem, galat }

class _Item {
  final _Jenis jenis;
  final String teks;
  final Uint8List? gambar;
  final Tx? tx;
  final NotifRule? rule;
  bool selesai;
  bool batal;

  _Item(
    this.jenis,
    this.teks, {
    this.gambar,
    this.tx,
    this.rule,
    this.selesai = false,
    this.batal = false,
  });
}

class AsistenPage extends StatefulWidget {
  final Prefs prefs;
  final String? promptAwal;
  const AsistenPage({super.key, required this.prefs, this.promptAwal});

  @override
  State<AsistenPage> createState() => _AsistenPageState();
}

class _AsistenPageState extends State<AsistenPage> {
  DompetAgent? _agent;
  final _items = <_Item>[];
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _picker = ImagePicker();
  bool _sibuk = false;
  Uint8List? _gambarSiap;
  String _mimeSiap = 'image/jpeg';

  static const _saran = [
    'Saya habis transfer 50rb pakai SeaBank buat makan',
    'Berapa saldo semua dompetku sekarang?',
    'Ringkas pengeluaranku bulan ini',
    'Kalau ada notif SeaBank bunga cair, catat pemasukan',
    'Analisis dan atur anggaran per kategori',
    'Tabunganku masih kurang berapa?',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.promptAwal != null && widget.promptAwal!.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _kirim(widget.promptAwal!);
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  DompetAgent get agent => _agent ??= DompetAgent(
        namaPengguna: widget.prefs.name,
        onLangkah: (l) => _tambah(_Item(_Jenis.langkah, l)),
        onUsulan: (id) => _tambah(_Item(_Jenis.usulan, id)),
        onTxTercatat: (tx) => _tambah(_Item(_Jenis.txTercatat, tx.id, tx: tx)),
        onDraftTx: (draft, alasan) =>
            _tambah(_Item(_Jenis.draftStruk, alasan, tx: draft)),
        onAturanDisimpan: (rule) =>
            _tambah(_Item(_Jenis.aturanNotif, rule.id, rule: rule)),
      );

  void _tambah(_Item i) {
    if (!mounted) return;
    setState(() => _items.add(i));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent + 260,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _pilihGambar() async {
    if (_sibuk) return;
    ImageSource? sumber;
    if (kIsWeb) {
      sumber = ImageSource.gallery;
    } else {
      sumber = await showModalBottomSheet<ImageSource>(
        context: context,
        backgroundColor: C.paper,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                    color: C.line, borderRadius: BorderRadius.circular(4)),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined, color: C.ink),
                title: Text('Ambil foto struk', style: tBody.copyWith(fontWeight: FontWeight.w600)),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined, color: C.ink),
                title: Text('Pilih dari galeri', style: tBody.copyWith(fontWeight: FontWeight.w600)),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
            ]),
          ),
        ),
      );
    }
    if (sumber == null) return;
    try {
      final file = await _picker.pickImage(
        source: sumber,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 85,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final name = file.name.toLowerCase();
      final mime = name.endsWith('.png')
          ? 'image/png'
          : name.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';
      if (!mounted) return;
      setState(() {
        _gambarSiap = bytes;
        _mimeSiap = mime;
      });
    } catch (e) {
      if (mounted) toast(context, 'Gagal mengambil gambar: $e');
    }
  }

  Future<void> _kirim(String teks, {bool sistem = false}) async {
    final t = teks.trim();
    final img = sistem ? null : _gambarSiap;
    final mime = _mimeSiap;
    if ((t.isEmpty && img == null) || _sibuk) return;
    _input.clear();
    setState(() {
      _gambarSiap = null;
      _sibuk = true;
    });
    _tambah(_Item(
      sistem ? _Jenis.sistem : _Jenis.pengguna,
      t.isEmpty && img != null ? 'Analisis struk ini' : t,
      gambar: img,
    ));
    try {
      final jawab = await agent.kirim(
        sistem ? '[Pesan sistem] $t' : t,
        gambar: img,
        mimeType: img == null ? null : mime,
      );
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
      return 'Server Gemini sedang sibuk. Sudah dicoba beberapa kali dengan beberapa model. '
          'Tunggu sebentar lalu kirim ulang.';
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

  Future<void> _batalkanTx(_Item it) async {
    if (it.tx == null || it.batal) return;
    await Repo.deleteTx(it.tx!);
    if (!mounted) return;
    setState(() => it.batal = true);
    toast(context, 'Transaksi dibatalkan dan saldo dikembalikan.');
  }

  Future<void> _simpanDraft(_Item it, Tx tx) async {
    if (it.selesai || it.batal) return;
    await Repo.addTx(tx);
    Native.checkBudget();
    if (!mounted) return;
    setState(() => it.selesai = true);
    toast(context, 'Transaksi dari struk berhasil disimpan.');
  }

  Future<void> _ubahDraft(_Item it, Tx draft) async {
    if (it.selesai || it.batal) return;
    // Buka form transaksi dengan data awal dari struk (tanpa id sehingga dibuat baru saat simpan).
    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: C.paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _EditDraftSheet(draft: draft, prefs: widget.prefs),
    );
    if (saved == true && mounted) {
      setState(() => it.selesai = true);
    }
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
              Text('Kirim foto struk, catat saldo lewat teks, atau latih notifikasi.',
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
                        _gambarSiap = null;
                      }),
              icon: const Icon(Icons.refresh, color: C.muted),
            ),
        ]),
      ),
      Expanded(
        child: _items.isEmpty
            ? _Kosong(
                onPilih: _kirim,
                onFoto: _pilihGambar,
                saran: _saran,
              )
            : ListView.builder(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                itemCount: _items.length + (_sibuk ? 1 : 0),
                itemBuilder: (c, i) {
                  if (i == _items.length) return const _Mengetik();
                  final it = _items[i];
                  switch (it.jenis) {
                    case _Jenis.pengguna:
                      return _Gelembung(teks: it.teks, kanan: true, gambar: it.gambar);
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
                    case _Jenis.txTercatat:
                      return _KartuTxTercatat(
                        tx: it.tx!,
                        batal: it.batal,
                        onBatal: () => _batalkanTx(it),
                        onEdit: () => bukaFormTx(context, edit: it.tx!, prefs: widget.prefs),
                      );
                    case _Jenis.draftStruk:
                      return _KartuDraftStruk(
                        draft: it.tx!,
                        alasan: it.teks,
                        selesai: it.selesai,
                        batal: it.batal,
                        onSimpan: () => _simpanDraft(it, it.tx!),
                        onUbah: () => _ubahDraft(it, it.tx!),
                        onBatal: () => setState(() => it.batal = true),
                      );
                    case _Jenis.aturanNotif:
                      return _KartuAturanNotif(rule: it.rule!);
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
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (_gambarSiap != null)
            Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: C.card,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.line),
              ),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(_gambarSiap!,
                      width: 52, height: 52, fit: BoxFit.cover),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Foto struk siap dikirim',
                        style: tBody.copyWith(fontWeight: FontWeight.w600, fontSize: 13.5)),
                    Text('Bisa langsung kirim atau tambah keterangan.',
                        style: tBody.copyWith(color: C.muted, fontSize: 12)),
                  ]),
                ),
                IconButton(
                  tooltip: 'Hapus gambar',
                  onPressed: () => setState(() => _gambarSiap = null),
                  icon: const Icon(Icons.close, size: 18, color: C.muted),
                ),
              ]),
            ),
          Row(children: [
            IconButton(
              tooltip: 'Kirim foto struk',
              onPressed: _sibuk ? null : _pilihGambar,
              icon: Icon(
                Icons.receipt_long_outlined,
                color: _gambarSiap != null ? C.inc : C.ink,
              ),
            ),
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
                  hintText: _gambarSiap != null
                      ? 'Tambah keterangan (opsional)...'
                      : 'Tulis perintah atau pertanyaan...',
                  hintStyle: tBody.copyWith(color: C.muted),
                  isDense: true,
                  filled: true,
                  fillColor: C.card,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
        ]),
      ),
    ]);
  }
}

class _Kosong extends StatelessWidget {
  final void Function(String) onPilih;
  final VoidCallback onFoto;
  final List<String> saran;
  const _Kosong({required this.onPilih, required this.onFoto, required this.saran});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      children: [
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Label('Yang bisa dilakukan asisten'),
            const SizedBox(height: 8),
            Text(
              '• Kirim foto struk atau bukti transfer untuk dianalisis otomatis (masuk/keluar) lalu disimpan.\n'
              '• Perintahkan catat transaksi atau atur saldo lewat teks (misal: "abis tf 50rb pakai SeaBank" atau "keluar cash 20rb").\n'
              '• Latih pembacaan notifikasi bank agar langsung diingat.\n'
              '• Analisis pengeluaran dan atur anggaran per kategori.',
              style: tBody.copyWith(fontSize: 13.5, color: C.inkSoft),
            ),
            const SizedBox(height: 12),
            LineButton(
              text: 'Kirim foto struk sekarang',
              leading: const Icon(Icons.receipt_long_outlined, size: 18),
              onPressed: onFoto,
            ),
          ]),
        ),
        const SizedBox(height: 18),
        const Label('Coba ketik atau pilih'),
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
  final Uint8List? gambar;
  const _Gelembung({required this.teks, required this.kanan, this.gambar});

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
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (gambar != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: Image.memory(gambar!, fit: BoxFit.cover),
              ),
            ),
            if (teks.isNotEmpty) const SizedBox(height: 8),
          ],
          if (teks.isNotEmpty)
            SelectableText(
              teks,
              style: tBody.copyWith(color: kanan ? Colors.white : C.ink, fontSize: 14.5),
            ),
        ]),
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
        Text('Asisten sedang memproses...', style: tBody.copyWith(color: C.muted, fontSize: 13)),
      ]),
    );
  }
}

/// Kartu transaksi yang langsung dicatat dari perintah teks, dengan tombol Batalkan.
class _KartuTxTercatat extends StatelessWidget {
  final Tx tx;
  final bool batal;
  final VoidCallback onBatal;
  final VoidCallback onEdit;
  const _KartuTxTercatat({
    required this.tx,
    required this.batal,
    required this.onBatal,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final warna = batal
        ? C.muted
        : tx.transfer
            ? C.ink
            : tx.masuk
                ? C.inc
                : C.out;
    final jenis = tx.transfer
        ? 'Pindah saldo'
        : tx.masuk
            ? 'Pemasukan'
            : 'Pengeluaran';
    final dompet = tx.transfer ? '${tx.wallet} → ${tx.toWallet}' : tx.wallet;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: warna.withValues(alpha: 0.45), width: 1.3),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(batal ? Icons.cancel_outlined : Icons.check_circle_outline,
              size: 18, color: warna),
          const SizedBox(width: 6),
          Expanded(
            child: Text(batal ? '$jenis dibatalkan' : '$jenis tercatat',
                style: TextStyle(
                    fontFamily: kFont, fontWeight: FontWeight.w700, color: warna)),
          ),
          Text(rp(tx.amount),
              style: numStyle(16,
                  color: warna,
                  weight: FontWeight.w800)),
        ]),
        const SizedBox(height: 6),
        Text(
          '$dompet · ${tx.category}${tx.note.isNotEmpty ? ' · ${tx.note}' : ''}',
          style: tBody.copyWith(fontSize: 13, color: C.inkSoft),
        ),
        if (!batal) ...[
          const SizedBox(height: 10),
          Row(children: [
            TextButton(
              onPressed: onBatal,
              style: TextButton.styleFrom(
                foregroundColor: C.out,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Batalkan',
                  style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 6),
            TextButton(
              onPressed: onEdit,
              style: TextButton.styleFrom(
                foregroundColor: C.ink,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text('Ubah',
                  style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w600)),
            ),
          ]),
        ],
      ]),
    );
  }
}

/// Kartu konfirmasi hasil analisis foto struk. Belum disimpan sampai pengguna tekan Simpan.
class _KartuDraftStruk extends StatelessWidget {
  final Tx draft;
  final String alasan;
  final bool selesai;
  final bool batal;
  final VoidCallback onSimpan;
  final VoidCallback onUbah;
  final VoidCallback onBatal;

  const _KartuDraftStruk({
    required this.draft,
    required this.alasan,
    required this.selesai,
    required this.batal,
    required this.onSimpan,
    required this.onUbah,
    required this.onBatal,
  });

  @override
  Widget build(BuildContext context) {
    final warna = selesai
        ? C.inc
        : batal
            ? C.muted
            : draft.transfer
                ? C.ink
                : draft.masuk
                    ? C.inc
                    : C.out;
    final jenis = draft.transfer
        ? 'Pindah saldo'
        : draft.masuk
            ? 'Pemasukan'
            : 'Pengeluaran';
    final status = selesai
        ? 'Sudah disimpan'
        : batal
            ? 'Dibatalkan'
            : 'Cek sebelum simpan';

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
          Icon(Icons.receipt_long_outlined, size: 18, color: warna),
          const SizedBox(width: 6),
          Expanded(
            child: Text('Hasil analisis struk',
                style: const TextStyle(
                    fontFamily: kFont, fontWeight: FontWeight.w700, color: C.ink)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(status,
                style: TextStyle(
                    fontFamily: kFont,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: warna)),
          ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: warna.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(jenis,
                style: TextStyle(
                    fontFamily: kFont, fontSize: 12, fontWeight: FontWeight.w700, color: warna)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(rp(draft.amount),
                style: numStyle(20, color: warna, weight: FontWeight.w800)),
          ),
        ]),
        const SizedBox(height: 8),
        _BarisInfo('Dompet', draft.transfer ? '${draft.wallet} → ${draft.toWallet}' : draft.wallet),
        if (!draft.transfer) _BarisInfo('Kategori', draft.category),
        if (draft.note.isNotEmpty) _BarisInfo('Catatan', draft.note),
        _BarisInfo('Tanggal', '${tglSedang(draft.date)}, ${jam(draft.date)}'),
        if (alasan.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(alasan, style: tBody.copyWith(fontSize: 12, color: C.muted)),
        ],
        if (!selesai && !batal) ...[
          const SizedBox(height: 12),
          Row(children: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: C.out,
                side: const BorderSide(color: C.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: onBatal,
              child: const Text('Batal', style: TextStyle(fontFamily: kFont)),
            ),
            const SizedBox(width: 8),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: C.ink,
                side: const BorderSide(color: C.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: onUbah,
              child: const Text('Ubah', style: TextStyle(fontFamily: kFont)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: warna,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: onSimpan,
                child: const Text('Simpan',
                    style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w700)),
              ),
            ),
          ]),
        ],
      ]),
    );
  }
}

class _BarisInfo extends StatelessWidget {
  final String k;
  final String v;
  const _BarisInfo(this.k, this.v);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
            width: 74,
            child: Text(k, style: tBody.copyWith(fontSize: 12.5, color: C.muted))),
        Expanded(
            child: Text(v,
                style: tBody.copyWith(fontSize: 13, fontWeight: FontWeight.w600))),
      ]),
    );
  }
}

/// Sheet edit cepat untuk draft struk sebelum disimpan.
class _EditDraftSheet extends StatefulWidget {
  final Tx draft;
  final Prefs prefs;
  const _EditDraftSheet({required this.draft, required this.prefs});

  @override
  State<_EditDraftSheet> createState() => _EditDraftSheetState();
}

class _EditDraftSheetState extends State<_EditDraftSheet> {
  late String _type;
  late String _kat;
  late String _dompet;
  late String _keDompet;
  late DateTime _tgl;
  late final TextEditingController _nominal;
  late final TextEditingController _catatan;

  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    _type = d.type;
    _kat = d.category;
    _dompet = d.wallet;
    _keDompet = d.toWallet.isNotEmpty ? d.toWallet : (_dompet == 'Tunai' ? 'SeaBank' : 'Tunai');
    _tgl = d.date;
    _nominal = TextEditingController(text: ribuan(d.amount));
    _catatan = TextEditingController(text: d.note);
  }

  @override
  void dispose() {
    _nominal.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    final n = angka(_nominal.text);
    if (n <= 0) return;
    if (_type == 'transfer' && _dompet == _keDompet) return;
    final tx = Tx(
      type: _type,
      amount: n,
      category: _type == 'transfer' ? 'Transfer' : _kat,
      wallet: _dompet,
      toWallet: _type == 'transfer' ? _keDompet : '',
      note: _catatan.text.trim(),
      date: _tgl,
      source: 'struk',
    );
    await Repo.addTx(tx);
    Native.checkBudget();
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final warna = _type == 'income'
        ? C.inc
        : _type == 'transfer'
            ? C.ink
            : C.out;
    final kats = _type == 'income' ? katMasuk : katKeluar;
    final dompetList = {...widget.prefs.dompetTampil, _dompet, if (_type == 'transfer') _keDompet}.toList();

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Ubah hasil struk', style: tTitle),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              Pill(
                text: 'Keluar',
                selected: _type == 'expense',
                activeColor: C.out,
                onTap: () => setState(() {
                  _type = 'expense';
                  if (!katKeluar.any((k) => k.nama == _kat)) _kat = katKeluar.first.nama;
                }),
              ),
              Pill(
                text: 'Masuk',
                selected: _type == 'income',
                activeColor: C.inc,
                onTap: () => setState(() {
                  _type = 'income';
                  if (!katMasuk.any((k) => k.nama == _kat)) _kat = katMasuk.first.nama;
                }),
              ),
              Pill(
                text: 'Pindah saldo',
                selected: _type == 'transfer',
                activeColor: C.ink,
                onTap: () => setState(() => _type = 'transfer'),
              ),
            ]),
            const SizedBox(height: 14),
            Field(
              controller: _nominal,
              label: 'Nominal',
              keyboard: TextInputType.number,
              formatters: [RibuanFormatter()],
              prefixText: 'Rp ',
              style: numStyle(20, color: warna),
            ),
            if (_type != 'transfer') ...[
              const SizedBox(height: 14),
              const Label('Kategori'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in kats)
                  Pill(
                    text: k.nama,
                    selected: _kat == k.nama,
                    activeColor: warna,
                    onTap: () => setState(() => _kat = k.nama),
                  ),
              ]),
            ],
            const SizedBox(height: 14),
            Label(_type == 'transfer' ? 'Dari dompet' : 'Dompet / bank'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final d in dompetList)
                Pill(
                  text: d,
                  selected: _dompet == d,
                  onTap: () => setState(() => _dompet = d),
                ),
            ]),
            if (_type == 'transfer') ...[
              const SizedBox(height: 14),
              const Label('Ke dompet'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final d in dompetList)
                  Pill(
                    text: d,
                    selected: _keDompet == d,
                    activeColor: C.inc,
                    onTap: () => setState(() => _keDompet = d),
                  ),
              ]),
            ],
            const SizedBox(height: 14),
            Field(controller: _catatan, label: 'Catatan'),
            const SizedBox(height: 18),
            InkButton(text: 'Simpan transaksi', color: warna, onPressed: _simpan),
          ],
        ),
      ),
    );
  }
}

class _KartuAturanNotif extends StatelessWidget {
  final NotifRule rule;
  const _KartuAturanNotif({required this.rule});

  @override
  Widget build(BuildContext context) {
    final warna = rule.aksi == 'abaikan'
        ? C.muted
        : rule.aksi == 'masuk'
            ? C.inc
            : C.out;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 6),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: warna.withValues(alpha: 0.45), width: 1.3),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.notifications_active_outlined, size: 18, color: warna),
          const SizedBox(width: 6),
          const Expanded(
            child: Text('Aturan notifikasi diingat',
                style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w700, color: C.ink)),
          ),
        ]),
        const SizedBox(height: 6),
        Text(
          'Jika notif ${rule.aplikasi.isEmpty ? 'dari aplikasi mana saja' : 'dari ${rule.aplikasi}'} '
          'mengandung "${rule.kataKunci}" → ${rule.aksiLabel}'
          '${rule.kategori.isNotEmpty ? ' (${rule.kategori})' : ''}.',
          style: tBody.copyWith(fontSize: 13, color: C.inkSoft),
        ),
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
