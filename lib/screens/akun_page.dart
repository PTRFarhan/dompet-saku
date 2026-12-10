import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models.dart';
import '../native.dart';
import '../repo.dart';
import '../tentang.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'aturan_notif_page.dart';
import 'dompet_page.dart';
import 'panduan_page.dart';

class AkunPage extends StatefulWidget {
  final Prefs prefs;
  const AkunPage({super.key, required this.prefs});

  @override
  State<AkunPage> createState() => _AkunPageState();
}

class _AkunPageState extends State<AkunPage> with WidgetsBindingObserver {
  bool _akses = false;
  bool _izinNotif = false;
  List<Map<String, dynamic>> _apps = [];
  List<String> _log = [];
  bool _tampilTersembunyi = false;
  final _cariApp = TextEditingController();
  final _uji = TextEditingController(
      text: 'Pembayaran QRIS berhasil sebesar Rp25.000 di Warung Kopi');
  String? _hasilUji;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _muat();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cariApp.dispose();
    _uji.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Setelah kembali dari halaman pengaturan Android, status diperbarui.
    if (state == AppLifecycleState.resumed) _muat();
  }

  Future<void> _muat() async {
    if (!Native.android) return;
    final a = await Native.notifAccess();
    final p = await Native.postNotifAllowed();
    final apps = await Native.apps();
    final log = await Native.log();
    if (!mounted) return;
    setState(() {
      _akses = a;
      _izinNotif = p;
      _apps = apps;
      _log = log;
    });
  }

  Future<void> _keluar() async {
    final ok = await konfirmasi(context, 'Keluar dari akun?',
        'Data tetap tersimpan di akunmu dan muncul lagi saat masuk kembali.',
        ya: 'Keluar');
    if (!ok) return;
    if (!kIsWeb) {
      try {
        await GoogleSignIn().signOut();
      } catch (_) {}
    }
    await FirebaseAuth.instance.signOut();
  }

  Future<void> _ubahNama() async {
    final c = TextEditingController(text: widget.prefs.name);
    final r = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Nama panggilan', style: tTitle.copyWith(fontSize: 18)),
        content: Field(controller: c, label: 'Nama', autofocus: true),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: C.muted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Simpan',
                  style: TextStyle(color: C.ink, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (r != null && r.isNotEmpty) Repo.savePrefs({'name': r});
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [
        Text('Akun', style: tTitle.copyWith(fontSize: 26, letterSpacing: -0.6)),
        const SizedBox(height: 16),
        Panel(
          child: Row(children: [
            CircleAvatar(
              radius: 22,
              backgroundColor: C.ink,
              child: Text(
                (widget.prefs.name.isNotEmpty ? widget.prefs.name : (user?.email ?? '?'))
                    .substring(0, 1)
                    .toUpperCase(),
                style: const TextStyle(
                    fontFamily: kFont, color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.prefs.name.isEmpty ? 'Tanpa nama' : widget.prefs.name,
                    style: tBody.copyWith(fontWeight: FontWeight.w700, fontSize: 16)),
                Text(user?.email ?? '', style: tBody.copyWith(color: C.muted, fontSize: 13)),
              ]),
            ),
            IconButton(
              onPressed: _ubahNama,
              icon: const Icon(Icons.edit_outlined, color: C.inkSoft, size: 20),
            ),
          ]),
        ),
        const SizedBox(height: 22),
        const Text('Bank, dompet & notifikasi', style: tTitle),
        const SizedBox(height: 8),
        LineButton(
          text: 'Atur bank, dompet & saldo (${widget.prefs.dompetTampil.length} aktif)',
          leading: const Icon(Icons.account_balance_outlined, size: 18),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const DompetPage())),
        ),
        const SizedBox(height: 8),
        LineButton(
          text: 'Latih pembacaan notifikasi (manual & AI)',
          leading: const Icon(Icons.tune_outlined, size: 18),
          onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => AturanNotifPage(prefs: widget.prefs))),
        ),
        const SizedBox(height: 8),
        LineButton(
          text: 'Panduan izin per merek HP',
          leading: const Icon(Icons.menu_book_outlined, size: 18),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const PanduanPage())),
        ),
        const SizedBox(height: 16),
        const Text('Catat otomatis dari notifikasi', style: tTitle),
        const SizedBox(height: 8),
        if (!Native.android) _infoWeb() else ..._bagianAndroid(),
        const SizedBox(height: 26),
        const Text('Tentang aplikasi', style: tTitle),
        const SizedBox(height: 8),
        const _Tentang(),
        const SizedBox(height: 20),
        LineButton(text: 'Keluar', onPressed: _keluar, color: C.out),
        const SizedBox(height: 16),
        Center(
          child: Text('Dompet Saku · data tersimpan di akun Firebase kamu',
              style: tBody.copyWith(color: C.muted, fontSize: 12)),
        ),
      ],
    );
  }

  Widget _infoWeb() {
    final apk = Uri.base.resolve('dompet-saku.apk');
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          'Fitur ini hanya ada di aplikasi Android, karena website tidak bisa membaca notifikasi HP. '
          'Di website kamu tetap bisa mencatat manual, dan semua data tersinkron dengan aplikasi.',
          style: tBody.copyWith(color: C.inkSoft),
        ),
        const SizedBox(height: 14),
        InkButton(
          text: 'Unduh aplikasi Android',
          icon: Icons.download_outlined,
          onPressed: () => launchUrl(apk),
        ),
      ]),
    );
  }

  List<Widget> _bagianAndroid() {
    final q = _cariApp.text.trim().toLowerCase();
    bool cocok(Map<String, dynamic> a) {
      final hidden = a['hidden'] == true;
      if (hidden && !_tampilTersembunyi) return false;
      if (q.isEmpty) return true;
      return '${a['label']} ${a['package']}'.toLowerCase().contains(q);
    }

    final hiddenCount = _apps.where((a) => a['hidden'] == true).length;
    final known = _apps.where((a) => a['known'] == true && cocok(a)).toList();
    final lain = _apps.where((a) => a['known'] != true && cocok(a)).toList();
    return [
      Text(
        'Aplikasi membaca notifikasi transaksi dari e-wallet dan bank, lalu mencatatnya sendiri. '
        'Promo, OTP, dan transaksi gagal diabaikan.',
        style: tBody.copyWith(color: C.muted, fontSize: 13.5),
      ),
      const SizedBox(height: 12),
      _StatusBaris(
        ok: _akses,
        judul: _akses ? 'Akses notifikasi aktif' : 'Akses notifikasi belum aktif',
        aksi: _akses ? 'Atur' : 'Aktifkan',
        onTap: Native.openNotifAccess,
      ),
      if (!_akses) ...[
        const SizedBox(height: 8),
        Panel(
          color: C.warn.withValues(alpha: 0.08),
          border: C.warn.withValues(alpha: 0.35),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Kalau tombol Dompet Saku abu-abu dan tidak bisa diaktifkan:',
                style: tBody.copyWith(fontWeight: FontWeight.w600, fontSize: 13.5)),
            const SizedBox(height: 6),
            Text(
              '1. Ketuk "Buka info aplikasi" di bawah.\n'
              '2. Ketuk titik tiga di pojok kanan atas, pilih "Izinkan setelan terbatas" (Allow restricted settings).\n'
              '3. Kembali ke sini lalu ketuk Aktifkan lagi.',
              style: tBody.copyWith(fontSize: 13),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: Native.openAppInfo,
              child: const Text('Buka info aplikasi  →',
                  style: TextStyle(
                      fontFamily: kFont, color: C.ink, fontWeight: FontWeight.w700)),
            ),
          ]),
        ),
      ],
      const SizedBox(height: 8),
      _StatusBaris(
        ok: _izinNotif,
        judul: _izinNotif ? 'Izin menampilkan peringatan aktif' : 'Izin menampilkan peringatan belum aktif',
        aksi: _izinNotif ? 'Atur' : 'Izinkan',
        onTap: () async {
          await Native.requestPostNotif();
          await Future.delayed(const Duration(seconds: 1));
          _muat();
        },
      ),
      const SizedBox(height: 18),
      Row(children: [
        const Label('Aplikasi yang dipantau'),
        const Spacer(),
        if (hiddenCount > 0)
          GestureDetector(
            onTap: () => setState(() => _tampilTersembunyi = !_tampilTersembunyi),
            child: Text(
              _tampilTersembunyi
                  ? 'Sembunyikan ($hiddenCount)'
                  : 'Lihat tersembunyi ($hiddenCount)',
              style: const TextStyle(
                  fontFamily: kFont, fontSize: 12, color: C.ink, fontWeight: FontWeight.w600),
            ),
          ),
      ]),
      const SizedBox(height: 8),
      if (_apps.length > 5) ...[
        TextField(
          controller: _cariApp,
          onChanged: (_) => setState(() {}),
          style: tBody.copyWith(fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Cari aplikasi bank terpasang...',
            hintStyle: tBody.copyWith(color: C.muted, fontSize: 13.5),
            prefixIcon: const Icon(Icons.search, size: 18, color: C.muted),
            isDense: true,
            filled: true,
            fillColor: C.card,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: C.line)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: C.ink)),
          ),
        ),
        const SizedBox(height: 8),
      ],
      if (known.isEmpty)
        Text('Belum ada aplikasi e-wallet atau bank yang dikenali di HP ini.',
            style: tBody.copyWith(color: C.muted, fontSize: 13))
      else
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(children: [
            for (var i = 0; i < known.length; i++) ...[
              if (i > 0) const Divider(color: C.line, height: 1),
              _AppBaris(
                app: known[i],
                onChanged: (v) async {
                  await Native.setApp(known[i]['package'] as String, v);
                  _muat();
                },
                onToggleHide: () async {
                  final h = known[i]['hidden'] == true;
                  await Native.setAppHidden(known[i]['package'] as String, !h);
                  _muat();
                },
              ),
            ],
          ]),
        ),
      if (lain.isNotEmpty) ...[
        const SizedBox(height: 14),
        const Label('Terdeteksi dari aplikasi lain'),
        const SizedBox(height: 4),
        Text('Notifikasi dari aplikasi ini terlihat seperti transaksi. Aktifkan jika ingin ikut dicatat.',
            style: tBody.copyWith(color: C.muted, fontSize: 12.5)),
        const SizedBox(height: 8),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          child: Column(children: [
            for (var i = 0; i < lain.length; i++) ...[
              if (i > 0) const Divider(color: C.line, height: 1),
              _AppBaris(
                app: lain[i],
                onChanged: (v) async {
                  await Native.setApp(lain[i]['package'] as String, v);
                  _muat();
                },
                onToggleHide: () async {
                  final h = lain[i]['hidden'] == true;
                  await Native.setAppHidden(lain[i]['package'] as String, !h);
                  _muat();
                },
              ),
            ],
          ]),
        ),
      ],
      const SizedBox(height: 18),
      const Label('Coba pembaca notifikasi'),
      const SizedBox(height: 8),
      Field(controller: _uji, label: 'Teks notifikasi'),
      const SizedBox(height: 8),
      Row(children: [
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: C.ink,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          onPressed: () async {
            final r = await Native.testParse(_uji.text);
            setState(() {
              _hasilUji = r == null
                  ? 'Tidak dikenali sebagai transaksi.'
                  : '${r['type'] == 'income' ? 'Masuk' : 'Keluar'} Rp${r['amount']} · ${r['category']}';
            });
          },
          child: const Text('Uji', style: TextStyle(fontFamily: kFont)),
        ),
        const SizedBox(width: 12),
        if (_hasilUji != null)
          Expanded(child: Text(_hasilUji!, style: tBody.copyWith(fontSize: 13.5))),
      ]),
      if (_log.isNotEmpty) ...[
        const SizedBox(height: 18),
        Row(children: [
          const Label('Catatan terakhir pembaca'),
          const Spacer(),
          GestureDetector(
            onTap: _muat,
            child: const Icon(Icons.refresh, size: 18, color: C.muted),
          ),
        ]),
        const SizedBox(height: 8),
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (final l in _log.take(15))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(l, style: tBody.copyWith(fontSize: 12, color: C.inkSoft)),
              ),
          ]),
        ),
      ],
    ];
  }
}

class _StatusBaris extends StatelessWidget {
  final bool ok;
  final String judul;
  final String aksi;
  final VoidCallback onTap;
  const _StatusBaris(
      {required this.ok, required this.judul, required this.aksi, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(children: [
        Icon(ok ? Icons.check_circle : Icons.error_outline,
            color: ok ? C.inc : C.warn, size: 20),
        const SizedBox(width: 10),
        Expanded(child: Text(judul, style: tBody.copyWith(fontWeight: FontWeight.w600))),
        TextButton(
          onPressed: onTap,
          child: Text(aksi,
              style: const TextStyle(
                  fontFamily: kFont, color: C.ink, fontWeight: FontWeight.w700)),
        ),
      ]),
    );
  }
}

class _AppBaris extends StatelessWidget {
  final Map<String, dynamic> app;
  final ValueChanged<bool> onChanged;
  final VoidCallback onToggleHide;
  const _AppBaris({
    required this.app,
    required this.onChanged,
    required this.onToggleHide,
  });

  @override
  Widget build(BuildContext context) {
    final hidden = app['hidden'] == true;
    return Row(children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('${app['label']}',
              style: tBody.copyWith(
                  fontWeight: FontWeight.w600,
                  color: hidden ? C.muted : C.ink)),
          Text('${app['package']}', style: tBody.copyWith(fontSize: 11.5, color: C.muted)),
        ]),
      ),
      IconButton(
        tooltip: hidden ? 'Tampilkan lagi' : 'Sembunyikan',
        onPressed: onToggleHide,
        icon: Icon(
          hidden ? Icons.visibility_outlined : Icons.visibility_off_outlined,
          size: 18,
          color: C.muted,
        ),
      ),
      Switch(
        value: app['watched'] == true,
        onChanged: onChanged,
        activeTrackColor: C.ink,
      ),
    ]);
  }
}


class _Tentang extends StatelessWidget {
  const _Tentang();

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Dompet Saku', style: tBody.copyWith(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 2),
        Text('$kKelompok · $kMataKuliah', style: tBody.copyWith(color: C.muted, fontSize: 13)),
        const SizedBox(height: 6),
        Text(kTopik, style: tBody.copyWith(fontSize: 13, color: C.inkSoft)),
        const SizedBox(height: 12),
        const Divider(color: C.line, height: 1),
        const SizedBox(height: 6),
        for (final a in kTim)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              CircleAvatar(
                radius: 15,
                backgroundColor: a == kTim.first ? C.ink : C.paperDim,
                child: Text(a.nama.substring(0, 1),
                    style: TextStyle(
                        fontFamily: kFont,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: a == kTim.first ? Colors.white : C.ink)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(a.nama, style: tBody.copyWith(fontWeight: FontWeight.w600)),
                  Text('${a.nim} · ${a.peran}',
                      style: tBody.copyWith(fontSize: 12.5, color: C.muted)),
                ]),
              ),
            ]),
          ),
      ]),
    );
  }
}
