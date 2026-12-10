import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../native.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'asisten_page.dart';

/// Halaman pelatihan pembacaan notifikasi (manual & lewat Asisten AI).
class AturanNotifPage extends StatefulWidget {
  final Prefs prefs;
  const AturanNotifPage({super.key, required this.prefs});

  @override
  State<AturanNotifPage> createState() => _AturanNotifPageState();
}

class _AturanNotifPageState extends State<AturanNotifPage> {
  bool _tabAturan = true;

  void _bukaForm({NotifRule? edit, String? awalKata, String? awalApp, String? awalContoh}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: C.paper,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _FormAturan(
        prefs: widget.prefs,
        edit: edit,
        awalKata: awalKata,
        awalApp: awalApp,
        awalContoh: awalContoh,
      ),
    );
  }

  void _latihLewatAi({NotifLog? log}) {
    final prompt = log == null
        ? 'Saya mau melatih aturan pembacaan notifikasi bank/e-wallet. '
            'Coba lihat notifikasi terakhir saya dan aturan yang sudah ada dulu.'
        : 'Saya mau melatih notifikasi ini dari ${log.wallet}: "${log.text}". '
            'Status sebelumnya: ${log.hasil}. Tanyakan ke saya mau diapakan (catat masuk, keluar, atau abaikan), lalu simpan aturannya.';
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(
            backgroundColor: C.paper,
            surfaceTintColor: Colors.transparent,
            title: Text('Latih lewat Asisten AI', style: tTitle.copyWith(fontSize: 18)),
          ),
          body: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: AsistenPage(prefs: widget.prefs, promptAwal: prompt),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleAktif(NotifRule r, bool v) async {
    await Repo.simpanAturan(NotifRule(
      id: r.id,
      kataKunci: r.kataKunci,
      aplikasi: r.aplikasi,
      aksi: r.aksi,
      kategori: r.kategori,
      dompet: r.dompet,
      catatan: r.catatan,
      aktif: v,
      sumber: r.sumber,
      contoh: r.contoh,
    ));
    if (Native.android) {
      Native.syncRules(await Repo.aturanSekali());
    }
  }

  Future<void> _hapus(NotifRule r) async {
    final ok = await konfirmasi(
      context,
      'Hapus aturan?',
      'Aturan untuk "${r.kataKunci}" akan dihapus.',
    );
    if (!ok) return;
    await Repo.hapusAturan(r.id);
    if (Native.android) {
      Native.syncRules(await Repo.aturanSekali());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.paper,
        surfaceTintColor: Colors.transparent,
        title: Text('Latih pembacaan notifikasi', style: tTitle.copyWith(fontSize: 19)),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(children: [
                Toggle2(
                  a: 'Aturan tersimpan',
                  b: 'Notifikasi masuk',
                  isA: _tabAturan,
                  onChanged: (v) => setState(() => _tabAturan = v),
                ),
                const SizedBox(height: 10),
                Row(children: [
                  Expanded(
                    child: InkButton(
                      text: 'Tambah aturan',
                      icon: Icons.add,
                      onPressed: () => _bukaForm(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LineButton(
                      text: 'Latih via AI',
                      leading: const Icon(Icons.auto_awesome_outlined, size: 18),
                      onPressed: () => _latihLewatAi(),
                    ),
                  ),
                ]),
              ]),
            ),
            Expanded(
              child: _tabAturan ? _daftarAturan() : _daftarLog(),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _daftarAturan() {
    return StreamBuilder<List<NotifRule>>(
      stream: Repo.aturan(),
      builder: (context, snap) {
        final list = snap.data ?? const <NotifRule>[];
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator(color: C.ink, strokeWidth: 2));
        }
        if (list.isEmpty) {
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 40),
            children: [
              Panel(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Label('Cara kerja pelatihan notifikasi'),
                  const SizedBox(height: 8),
                  Text(
                    'Aturan buatanmu dicek LEBIH DULU sebelum pembaca bawaan.\n\n'
                    'Contoh:\n'
                    '• Jika notif SeaBank mengandung "bunga cair" → Catat pemasukan (Lainnya).\n'
                    '• Jika notif mengandung "autodebet kos" → Catat pengeluaran (Tagihan).\n'
                    '• Jika notif mengandung "koin shopee" → Abaikan.\n\n'
                    'Semua aturan tersimpan di akunmu dan otomatis diingat di HP Android.',
                    style: tBody.copyWith(fontSize: 13.5, color: C.inkSoft),
                  ),
                ]),
              ),
            ],
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final r = list[i];
            final warna = r.aksi == 'abaikan'
                ? C.muted
                : r.aksi == 'masuk'
                    ? C.inc
                    : C.out;
            return Panel(
              onTap: () => _bukaForm(edit: r),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: warna.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(r.aksiLabel,
                        style: TextStyle(
                            fontFamily: kFont,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: warna)),
                  ),
                  const SizedBox(width: 8),
                  if (r.sumber == 'ai')
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: C.paperDim,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text('dari AI',
                          style: tBody.copyWith(fontSize: 11, color: C.muted)),
                    ),
                  const Spacer(),
                  Switch(
                    value: r.aktif,
                    onChanged: (v) => _toggleAktif(r, v),
                    activeTrackColor: C.ink,
                  ),
                ]),
                const SizedBox(height: 4),
                Text('Kata kunci: "${r.kataKunci}"',
                    style: tBody.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(
                  [
                    r.aplikasi.isEmpty ? 'Semua aplikasi' : 'Aplikasi: ${r.aplikasi}',
                    if (r.kategori.isNotEmpty) 'Kategori: ${r.kategori}',
                    if (r.dompet.isNotEmpty) 'Dompet: ${r.dompet}',
                  ].join(' · '),
                  style: tBody.copyWith(fontSize: 12.5, color: C.muted),
                ),
                if (r.catatan.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text('Catatan: ${r.catatan}',
                      style: tBody.copyWith(fontSize: 12.5, color: C.inkSoft)),
                ],
                const SizedBox(height: 6),
                Row(mainAxisAlignment: MainAxisAlignment.end, children: [
                  TextButton(
                    onPressed: () => _hapus(r),
                    style: TextButton.styleFrom(
                      foregroundColor: C.out,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Hapus', style: TextStyle(fontFamily: kFont)),
                  ),
                ]),
              ]),
            );
          },
        );
      },
    );
  }

  Widget _daftarLog() {
    return StreamBuilder<List<NotifLog>>(
      stream: Repo.notifLog(),
      builder: (context, snap) {
        final list = snap.data ?? const <NotifLog>[];
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator(color: C.ink, strokeWidth: 2));
        }
        if (list.isEmpty) {
          return const EmptyNote(
            'Belum ada notifikasi bank/e-wallet yang terekam.\n'
            'Pastikan akses notifikasi aktif di HP Android.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final l = list[i];
            return Panel(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text(l.wallet, style: tBody.copyWith(fontWeight: FontWeight.w700)),
                  const Spacer(),
                  Text('${tglSedang(l.time)}, ${jam(l.time)}',
                      style: tBody.copyWith(fontSize: 11.5, color: C.muted)),
                ]),
                const SizedBox(height: 4),
                Text(l.text, style: tBody.copyWith(fontSize: 13.5, color: C.inkSoft)),
                const SizedBox(height: 6),
                Text('Hasil: ${l.hasil}',
                    style: tBody.copyWith(fontSize: 12, color: C.muted)),
                const SizedBox(height: 8),
                Row(children: [
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: C.ink,
                      side: const BorderSide(color: C.line),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _bukaForm(
                      awalApp: l.wallet,
                      awalKata: _ambilKataKunciSaran(l.text),
                      awalContoh: l.text,
                    ),
                    child: const Text('Buat aturan', style: TextStyle(fontFamily: kFont, fontSize: 12.5)),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: C.inc,
                      side: const BorderSide(color: C.line),
                      visualDensity: VisualDensity.compact,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    onPressed: () => _latihLewatAi(log: l),
                    child: const Text('Latih lewat AI', style: TextStyle(fontFamily: kFont, fontSize: 12.5)),
                  ),
                ]),
              ]),
            );
          },
        );
      },
    );
  }

  /// Ambil 3 kata pertama yang bukan nominal sebagai saran awal kata kunci.
  String _ambilKataKunciSaran(String teks) {
    final bersih = teks.replaceAll(RegExp(r'(?i)\b(?:rp|idr)\s*\.?\s*[0-9.,]+'), '').trim();
    final kata = bersih.split(RegExp(r'\s+')).where((w) => w.length >= 3).take(3).toList();
    return kata.join(' ');
  }
}

class _FormAturan extends StatefulWidget {
  final Prefs prefs;
  final NotifRule? edit;
  final String? awalKata;
  final String? awalApp;
  final String? awalContoh;

  const _FormAturan({
    required this.prefs,
    this.edit,
    this.awalKata,
    this.awalApp,
    this.awalContoh,
  });

  @override
  State<_FormAturan> createState() => _FormAturanState();
}

class _FormAturanState extends State<_FormAturan> {
  late final TextEditingController _kata;
  late final TextEditingController _app;
  late final TextEditingController _dompet;
  late final TextEditingController _catatan;
  late String _aksi;
  late String _kat;
  String? _err;
  bool _simpan = false;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    _kata = TextEditingController(text: e?.kataKunci ?? widget.awalKata ?? '');
    _app = TextEditingController(text: e?.aplikasi ?? widget.awalApp ?? '');
    _dompet = TextEditingController(text: e?.dompet ?? '');
    _catatan = TextEditingController(text: e?.catatan ?? '');
    _aksi = e?.aksi ?? 'keluar';
    _kat = e?.kategori.isNotEmpty == true
        ? e!.kategori
        : (_aksi == 'masuk' ? katMasuk.first.nama : katKeluar.first.nama);
  }

  @override
  void dispose() {
    _kata.dispose();
    _app.dispose();
    _dompet.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final k = _kata.text.trim();
    if (k.isEmpty) {
      setState(() => _err = 'Isi minimal satu kata kunci.');
      return;
    }
    setState(() {
      _simpan = true;
      _err = null;
    });
    final rule = NotifRule(
      id: widget.edit?.id ?? '',
      kataKunci: k,
      aplikasi: _app.text.trim(),
      aksi: _aksi,
      kategori: _aksi == 'abaikan' ? '' : _kat,
      dompet: _dompet.text.trim(),
      catatan: _catatan.text.trim(),
      aktif: widget.edit?.aktif ?? true,
      sumber: widget.edit?.sumber ?? 'manual',
      contoh: widget.edit?.contoh ?? widget.awalContoh ?? '',
    );
    await Repo.simpanAturan(rule);
    if (Native.android) {
      Native.syncRules(await Repo.aturanSekali());
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final kats = _aksi == 'masuk' ? katMasuk : katKeluar;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.edit == null ? 'Tambah aturan notifikasi' : 'Ubah aturan notifikasi',
                style: tTitle),
            const SizedBox(height: 14),
            Field(
              controller: _kata,
              label: 'Kata kunci di notifikasi',
              hint: 'Misal: bunga cair (pisahkan koma jika lebih dari satu)',
            ),
            const SizedBox(height: 12),
            Field(
              controller: _app,
              label: 'Aplikasi / bank (opsional)',
              hint: 'Kosongkan untuk semua aplikasi, misal: SeaBank, BCA',
            ),
            const SizedBox(height: 14),
            const Label('Jika cocok, lakukan'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Pill(
                text: 'Catat pengeluaran',
                selected: _aksi == 'keluar',
                activeColor: C.out,
                onTap: () => setState(() {
                  _aksi = 'keluar';
                  if (!katKeluar.any((k) => k.nama == _kat)) _kat = katKeluar.first.nama;
                }),
              ),
              Pill(
                text: 'Catat pemasukan',
                selected: _aksi == 'masuk',
                activeColor: C.inc,
                onTap: () => setState(() {
                  _aksi = 'masuk';
                  if (!katMasuk.any((k) => k.nama == _kat)) _kat = katMasuk.first.nama;
                }),
              ),
              Pill(
                text: 'Abaikan',
                selected: _aksi == 'abaikan',
                activeColor: C.ink,
                onTap: () => setState(() => _aksi = 'abaikan'),
              ),
            ]),
            if (_aksi != 'abaikan') ...[
              const SizedBox(height: 14),
              const Label('Kategori'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final k in kats)
                  Pill(
                    text: k.nama,
                    selected: _kat == k.nama,
                    activeColor: _aksi == 'masuk' ? C.inc : C.out,
                    onTap: () => setState(() => _kat = k.nama),
                  ),
              ]),
              const SizedBox(height: 12),
              Field(
                controller: _dompet,
                label: 'Dompet tujuan (opsional)',
                hint: 'Kosongkan agar otomatis ikut nama aplikasi',
              ),
              const SizedBox(height: 12),
              Field(
                controller: _catatan,
                label: 'Catatan khusus (opsional)',
                hint: 'Kosongkan agar pakai isi teks notifikasi',
              ),
            ],
            if (_err != null) ...[
              const SizedBox(height: 10),
              Text(_err!, style: tBody.copyWith(color: C.out)),
            ],
            const SizedBox(height: 18),
            InkButton(text: 'Simpan aturan', loading: _simpan, onPressed: _save),
          ],
        ),
      ),
    );
  }
}
