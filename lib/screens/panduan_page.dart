import 'package:flutter/material.dart';

import '../native.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Tombol pintas yang bisa ditempel pada satu langkah.
enum Aksi { infoAplikasi, aksesNotifikasi, izinNotifikasi }

class Langkah {
  final String judul;
  final List<String> butir;
  final Aksi? aksi;
  const Langkah(this.judul, this.butir, [this.aksi]);
}

class Merek {
  final String id;
  final String nama;
  final String os;
  final List<Langkah> langkah;
  const Merek(this.id, this.nama, this.os, this.langkah);
}

// -----------------------------------------------------------------------------
// Isi panduan
// -----------------------------------------------------------------------------

const _cariSetelan =
    'Kalau nama menu di HP kamu sedikit berbeda, ketik kata kuncinya di kolom pencarian Setelan.';

const List<Merek> daftarMerek = [
  Merek('xiaomi', 'Xiaomi / Redmi', 'HyperOS (juga MIUI 14)', [
    Langkah('1. Izinkan setelan terbatas', [
      'Buka Dompet Saku, masuk tab Akun, ketuk Aktifkan. Jika muncul pesan "Aplikasi tidak diberi akses" atau tombolnya abu-abu, ketuk Tutup. Langkah ini wajib dilakukan sekali supaya menu izin di bawah muncul.',
      'Buka Setelan > Aplikasi > Kelola aplikasi > Dompet Saku.',
      'Gulir ke paling bawah halaman, ketuk "Izinkan setelan terbatas". Jika tidak ada di bawah, ketuk titik tiga di pojok kanan atas.',
      'Konfirmasi dengan PIN, pola, atau sidik jari.',
    ], Aksi.infoAplikasi),
    Langkah('2. Aktifkan akses notifikasi', [
      'Kembali ke Dompet Saku, tab Akun, ketuk Aktifkan.',
      'Di daftar yang muncul, ketuk Dompet Saku lalu nyalakan "Izinkan akses notifikasi" dan ketuk Izinkan.',
      'Jalan lain: Setelan > Privasi & keamanan > Izin khusus > Akses notifikasi > Dompet Saku.',
    ], Aksi.aksesNotifikasi),
    Langkah('3. Izinkan menampilkan peringatan', [
      'Saat aplikasi pertama kali dibuka akan muncul dialog izin notifikasi, pilih Izinkan.',
      'Jika terlewat: Setelan > Aplikasi > Kelola aplikasi > Dompet Saku > Notifikasi, nyalakan "Tampilkan notifikasi".',
      'Di kategori "Peringatan anggaran", nyalakan juga Notifikasi mengambang dan Layar kunci supaya peringatan boros terlihat.',
    ], Aksi.izinNotifikasi),
    Langkah('4. Supaya tidak dimatikan sistem', [
      'Setelan > Aplikasi > Kelola aplikasi > Dompet Saku, nyalakan "Mulai otomatis".',
      'Di halaman yang sama ketuk Penghemat baterai, pilih "Tidak ada batasan".',
      'Buka layar aplikasi terbaru, tekan lama kartu Dompet Saku, ketuk ikon gembok.',
    ], Aksi.infoAplikasi),
  ]),
  Merek('poco', 'POCO', 'HyperOS (POCO Launcher)', [
    Langkah('1. Izinkan setelan terbatas', [
      'Buka Dompet Saku, masuk tab Akun, ketuk Aktifkan. Jika muncul pesan "Aplikasi tidak diberi akses", ketuk Tutup. Ini perlu supaya menu izin di bawah muncul.',
      'Buka Setelan > Aplikasi > Kelola aplikasi > Dompet Saku.',
      'Gulir ke paling bawah, ketuk "Izinkan setelan terbatas". Jika tidak ada, ketuk titik tiga di pojok kanan atas.',
      'Konfirmasi dengan PIN atau sidik jari.',
    ], Aksi.infoAplikasi),
    Langkah('2. Aktifkan akses notifikasi', [
      'Kembali ke Dompet Saku, tab Akun, ketuk Aktifkan.',
      'Ketuk Dompet Saku, nyalakan "Izinkan akses notifikasi", lalu Izinkan.',
      'Jalan lain: Setelan > Privasi & keamanan > Izin khusus > Akses notifikasi.',
    ], Aksi.aksesNotifikasi),
    Langkah('3. Izinkan menampilkan peringatan', [
      'Pilih Izinkan pada dialog izin notifikasi saat aplikasi dibuka.',
      'Jika terlewat: Setelan > Aplikasi > Kelola aplikasi > Dompet Saku > Notifikasi, nyalakan "Tampilkan notifikasi".',
    ], Aksi.izinNotifikasi),
    Langkah('4. Supaya tidak dimatikan sistem', [
      'Di halaman info Dompet Saku, nyalakan "Mulai otomatis".',
      'Ketuk Penghemat baterai, pilih "Tidak ada batasan".',
      'Di layar aplikasi terbaru POCO Launcher, geser kartu Dompet Saku ke bawah atau tekan lama, lalu pilih Kunci.',
    ], Aksi.infoAplikasi),
  ]),
  Merek('samsung', 'Samsung', 'One UI 6, 7, 8', [
    Langkah('1. Izinkan pengaturan terbatas', [
      'Buka Dompet Saku, tab Akun, ketuk Aktifkan. Jika muncul pesan "Pengaturan terbatas", ketuk OK.',
      'Buka Pengaturan > Aplikasi > Dompet Saku.',
      'Ketuk titik tiga di pojok kanan atas, pilih "Izinkan pengaturan terbatas".',
      'Konfirmasi dengan PIN, pola, atau sidik jari.',
    ], Aksi.infoAplikasi),
    Langkah('2. Aktifkan akses notifikasi', [
      'Kembali ke Dompet Saku, tab Akun, ketuk Aktifkan.',
      'Nyalakan Dompet Saku pada daftar, lalu ketuk Izinkan.',
      'Jalan lain: Pengaturan > Notifikasi > Pengaturan lanjutan > Notifikasi perangkat & aplikasi (atau Akses notifikasi) > Dompet Saku.',
    ], Aksi.aksesNotifikasi),
    Langkah('3. Izinkan menampilkan peringatan', [
      'Pilih Izinkan pada dialog izin notifikasi saat aplikasi dibuka.',
      'Jika terlewat: Pengaturan > Aplikasi > Dompet Saku > Notifikasi, nyalakan "Izinkan notifikasi".',
      'Ketuk kategori "Peringatan anggaran", pilih gaya "Peringatan" supaya muncul di atas layar.',
    ], Aksi.izinNotifikasi),
    Langkah('4. Supaya tidak dimatikan sistem', [
      'Pengaturan > Aplikasi > Dompet Saku > Baterai, pilih "Tidak dibatasi".',
      'Pengaturan > Baterai > Batas penggunaan latar belakang, pastikan Dompet Saku tidak ada di "Aplikasi tidur" maupun "Aplikasi tidur nyenyak".',
    ], Aksi.infoAplikasi),
  ]),
  Merek('vivo', 'vivo / iQOO', 'Funtouch OS 14, 15 dan OriginOS', [
    Langkah('1. Izinkan setelan terbatas', [
      'Buka Dompet Saku, tab Akun, ketuk Aktifkan. Jika muncul pesan setelan terbatas, ketuk OK.',
      'Buka Setelan > Aplikasi > Semua aplikasi (atau Manajemen aplikasi) > Dompet Saku.',
      'Ketuk titik tiga di pojok kanan atas, pilih "Izinkan setelan terbatas".',
      'Konfirmasi dengan PIN atau sidik jari.',
    ], Aksi.infoAplikasi),
    Langkah('2. Aktifkan akses notifikasi', [
      'Kembali ke Dompet Saku, tab Akun, ketuk Aktifkan, lalu nyalakan Dompet Saku.',
      'Jalan lain: Setelan > Aplikasi > Akses aplikasi khusus > Akses notifikasi > Dompet Saku.',
    ], Aksi.aksesNotifikasi),
    Langkah('3. Izinkan menampilkan peringatan', [
      'Pilih Izinkan pada dialog izin notifikasi saat aplikasi dibuka.',
      'Jika terlewat: Setelan > Notifikasi & bilah status > Kelola notifikasi > Dompet Saku, nyalakan "Izinkan notifikasi".',
      'Nyalakan juga "Tampilkan di layar kunci" dan "Notifikasi banner".',
    ], Aksi.izinNotifikasi),
    Langkah('4. Supaya tidak dimatikan sistem', [
      'Setelan > Baterai > Manajemen konsumsi daya latar belakang > Dompet Saku, pilih "Izinkan penggunaan daya tinggi di latar belakang".',
      'Buka aplikasi iManager > Manajemen aplikasi > Mulai otomatis, nyalakan Dompet Saku.',
      'Di layar aplikasi terbaru, tarik kartu Dompet Saku ke bawah untuk menguncinya.',
    ], Aksi.infoAplikasi),
  ]),
  Merek('oppo', 'OPPO / realme', 'ColorOS 14, 15 dan realme UI', [
    Langkah('1. Izinkan setelan terbatas', [
      'Buka Dompet Saku, tab Akun, ketuk Aktifkan. Jika muncul pesan setelan terbatas, ketuk OK.',
      'Buka Setelan > Aplikasi > Manajemen aplikasi > Dompet Saku.',
      'Ketuk titik tiga di pojok kanan atas, pilih "Izinkan setelan terbatas".',
      'Konfirmasi dengan PIN atau sidik jari.',
    ], Aksi.infoAplikasi),
    Langkah('2. Aktifkan akses notifikasi', [
      'Kembali ke Dompet Saku, tab Akun, ketuk Aktifkan, lalu nyalakan Dompet Saku.',
      'Jalan lain: Setelan > Aplikasi > Akses aplikasi khusus > Akses notifikasi perangkat & aplikasi > Dompet Saku.',
    ], Aksi.aksesNotifikasi),
    Langkah('3. Izinkan menampilkan peringatan', [
      'Pilih Izinkan pada dialog izin notifikasi saat aplikasi dibuka.',
      'Jika terlewat: Setelan > Notifikasi & bilah status > Kelola notifikasi > Dompet Saku, nyalakan "Izinkan notifikasi".',
      'Nyalakan juga "Notifikasi banner" dan "Layar kunci".',
    ], Aksi.izinNotifikasi),
    Langkah('4. Supaya tidak dimatikan sistem', [
      'Setelan > Aplikasi > Manajemen aplikasi > Dompet Saku > Penggunaan baterai.',
      'Nyalakan "Izinkan aktivitas latar belakang", "Izinkan peluncuran otomatis", dan "Izinkan aplikasi lain meluncurkan" jika ada.',
      'Di layar aplikasi terbaru, ketuk titik tiga pada kartu Dompet Saku lalu pilih Kunci.',
    ], Aksi.infoAplikasi),
  ]),
  Merek('infinix', 'Infinix / Tecno / itel', 'XOS 13, 14, 15 dan HiOS', [
    Langkah('1. Izinkan setelan terbatas', [
      'Buka Dompet Saku, tab Akun, ketuk Aktifkan. Jika muncul pesan setelan terbatas, ketuk OK.',
      'Buka Setelan > Aplikasi > Info aplikasi (atau Lihat semua aplikasi) > Dompet Saku.',
      'Ketuk titik tiga di pojok kanan atas, pilih "Izinkan setelan terbatas".',
      'Konfirmasi dengan PIN atau sidik jari.',
    ], Aksi.infoAplikasi),
    Langkah('2. Aktifkan akses notifikasi', [
      'Kembali ke Dompet Saku, tab Akun, ketuk Aktifkan, lalu nyalakan Dompet Saku.',
      'Jalan lain: Setelan > Aplikasi > Akses aplikasi khusus > Akses notifikasi perangkat & aplikasi > Dompet Saku.',
    ], Aksi.aksesNotifikasi),
    Langkah('3. Izinkan menampilkan peringatan', [
      'Pilih Izinkan pada dialog izin notifikasi saat aplikasi dibuka.',
      'Jika terlewat: Setelan > Aplikasi > Info aplikasi > Dompet Saku > Notifikasi, nyalakan "Semua notifikasi Dompet Saku".',
    ], Aksi.izinNotifikasi),
    Langkah('4. Supaya tidak dimatikan sistem', [
      'Setelan > Baterai > Pengoptimalan baterai (atau Manajemen daya aplikasi) > Dompet Saku, pilih "Jangan optimalkan" atau "Tidak dibatasi".',
      'Buka Phone Master > Manajemen mulai otomatis (Auto-start), nyalakan Dompet Saku.',
      'Di layar aplikasi terbaru, tarik kartu Dompet Saku ke bawah untuk menguncinya.',
    ], Aksi.infoAplikasi),
  ]),
  Merek('lain', 'Merek lain', 'Android 13 ke atas', [
    Langkah('1. Izinkan setelan terbatas', [
      'Buka Dompet Saku, tab Akun, ketuk Aktifkan. Jika muncul pesan setelan terbatas, tutup pesannya.',
      'Buka Setelan > Aplikasi > Dompet Saku.',
      'Ketuk titik tiga di pojok kanan atas (atau gulir ke bawah), pilih "Izinkan setelan terbatas".',
    ], Aksi.infoAplikasi),
    Langkah('2. Aktifkan akses notifikasi', [
      'Kembali ke Dompet Saku, tab Akun, ketuk Aktifkan, lalu nyalakan Dompet Saku.',
      'Jalan lain: cari "Akses notifikasi" di kolom pencarian Setelan.',
    ], Aksi.aksesNotifikasi),
    Langkah('3. Izinkan menampilkan peringatan', [
      'Pilih Izinkan pada dialog izin notifikasi.',
      'Jika terlewat: Setelan > Aplikasi > Dompet Saku > Notifikasi, nyalakan semua notifikasi.',
    ], Aksi.izinNotifikasi),
    Langkah('4. Supaya tidak dimatikan sistem', [
      'Setelan > Aplikasi > Dompet Saku > Baterai, pilih "Tidak dibatasi" atau "Jangan optimalkan".',
    ], Aksi.infoAplikasi),
  ]),
];

String tebakMerek(String manufaktur, String brand) {
  final m = '$manufaktur $brand'.toLowerCase();
  if (m.contains('poco')) return 'poco';
  if (m.contains('xiaomi') || m.contains('redmi')) return 'xiaomi';
  if (m.contains('samsung')) return 'samsung';
  if (m.contains('vivo') || m.contains('iqoo')) return 'vivo';
  if (m.contains('oppo') || m.contains('realme') || m.contains('oneplus')) return 'oppo';
  if (m.contains('infinix') || m.contains('tecno') || m.contains('itel') || m.contains('transsion')) {
    return 'infinix';
  }
  return 'lain';
}

// -----------------------------------------------------------------------------
// Halaman
// -----------------------------------------------------------------------------

class PanduanPage extends StatefulWidget {
  const PanduanPage({super.key});

  @override
  State<PanduanPage> createState() => _PanduanPageState();
}

class _PanduanPageState extends State<PanduanPage> with WidgetsBindingObserver {
  String _pilih = 'xiaomi';
  String? _hpIni;
  bool _akses = false;
  bool _izin = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _muat(awal: true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) _muat();
  }

  Future<void> _muat({bool awal = false}) async {
    if (!Native.android) return;
    final info = await Native.deviceInfo();
    final a = await Native.notifAccess();
    final p = await Native.postNotifAllowed();
    if (!mounted) return;
    setState(() {
      _akses = a;
      _izin = p;
      if (info != null) {
        final id = tebakMerek('${info['manufacturer']}', '${info['brand']}');
        _hpIni = '${info['manufacturer']} ${info['model']} (Android ${info['release']})';
        if (awal) _pilih = id;
      }
    });
  }

  Future<void> _jalankan(Aksi a) async {
    switch (a) {
      case Aksi.infoAplikasi:
        await Native.openAppInfo();
      case Aksi.aksesNotifikasi:
        await Native.openNotifAccess();
      case Aksi.izinNotifikasi:
        await Native.requestPostNotif();
        await Future.delayed(const Duration(seconds: 1));
        _muat();
    }
  }

  @override
  Widget build(BuildContext context) {
    final merek = daftarMerek.firstWhere((m) => m.id == _pilih);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.paper,
        surfaceTintColor: C.paper,
        foregroundColor: C.ink,
        title: const Text('Panduan izin',
            style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w700)),
      ),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
            children: [
              Text(
                'Dua izin ini membuat Dompet Saku bisa mencatat transaksi dari notifikasi '
                'e-wallet dan bank, serta memberi peringatan saat pengeluaran boros atau terlalu irit.',
                style: tBody.copyWith(color: C.muted),
              ),
              const SizedBox(height: 14),
              if (Native.android) ...[
                _Status(ok: _akses, teks: _akses ? 'Akses notifikasi aktif' : 'Akses notifikasi belum aktif'),
                const SizedBox(height: 8),
                _Status(
                    ok: _izin,
                    teks: _izin
                        ? 'Izin menampilkan peringatan aktif'
                        : 'Izin menampilkan peringatan belum aktif'),
                if (_hpIni != null) ...[
                  const SizedBox(height: 8),
                  Text('HP ini: $_hpIni', style: tBody.copyWith(fontSize: 12.5, color: C.muted)),
                ],
                const SizedBox(height: 18),
              ] else ...[
                Panel(
                  color: C.warn.withValues(alpha: 0.08),
                  border: C.warn.withValues(alpha: 0.35),
                  child: Text(
                    'Panduan ini untuk aplikasi Android. Pasang dulu APK Dompet Saku di HP, '
                    'lalu ikuti langkah sesuai merek HP kamu.',
                    style: tBody.copyWith(fontSize: 13.5),
                  ),
                ),
                const SizedBox(height: 18),
              ],
              const Label('Pilih merek HP'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in daftarMerek)
                  Pill(
                    text: m.nama,
                    selected: _pilih == m.id,
                    onTap: () => setState(() => _pilih = m.id),
                  ),
              ]),
              const SizedBox(height: 16),
              Text(merek.nama, style: tTitle),
              Text(merek.os, style: tBody.copyWith(color: C.muted, fontSize: 13)),
              const SizedBox(height: 12),
              const _Pembuka(),
              const SizedBox(height: 10),
              for (final l in merek.langkah) ...[
                _KartuLangkah(
                  langkah: l,
                  onAksi: (Native.android && l.aksi != null) ? () => _jalankan(l.aksi!) : null,
                ),
                const SizedBox(height: 10),
              ],
              const _Penutup(),
              const SizedBox(height: 12),
              Text(_cariSetelan, style: tBody.copyWith(fontSize: 12.5, color: C.muted)),
            ],
          ),
        ),
      ),
    );
  }
}

class _Status extends StatelessWidget {
  final bool ok;
  final String teks;
  const _Status({required this.ok, required this.teks});

  @override
  Widget build(BuildContext context) => Panel(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Icon(ok ? Icons.check_circle : Icons.error_outline, color: ok ? C.inc : C.warn, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(teks, style: tBody.copyWith(fontWeight: FontWeight.w600))),
        ]),
      );
}

/// Langkah 0: kalau APK diblokir Play Protect saat dipasang.
class _Pembuka extends StatelessWidget {
  const _Pembuka();

  @override
  Widget build(BuildContext context) => _KartuLangkah(
        langkah: const Langkah('0. Jika pemasangan APK diblokir', [
          'Muncul pesan Google Play Protect "Aplikasi diblokir untuk melindungi perangkat Anda" karena aplikasi meminta akses notifikasi dan dipasang dari luar Play Store.',
          'Buka Play Store, ketuk foto profil > Play Protect > ikon gear, matikan "Pindai aplikasi dengan Play Protect".',
          'Pasang ulang dompet-saku.apk.',
          'Setelah terpasang dan izin selesai diatur, nyalakan lagi pemindaian Play Protect.',
        ]),
        redup: true,
      );
}

class _Penutup extends StatelessWidget {
  const _Penutup();

  @override
  Widget build(BuildContext context) => const _KartuLangkah(
        langkah: Langkah('5. Cek hasilnya', [
          'Di tab Akun, kedua status harus bercentang hijau.',
          'Coba transfer atau bayar nominal kecil lewat e-wallet atau bank. Transaksi akan muncul di Beranda dengan label "otomatis".',
          'Jika tidak tercatat, buka tab Akun dan lihat bagian "Catatan terakhir pembaca", atau tempel teks notifikasinya di kotak "Coba pembaca notifikasi".',
        ]),
      );
}

class _KartuLangkah extends StatelessWidget {
  final Langkah langkah;
  final VoidCallback? onAksi;
  final bool redup;
  const _KartuLangkah({required this.langkah, this.onAksi, this.redup = false});

  String get _labelAksi {
    switch (langkah.aksi) {
      case Aksi.infoAplikasi:
        return 'Buka info aplikasi';
      case Aksi.aksesNotifikasi:
        return 'Buka akses notifikasi';
      case Aksi.izinNotifikasi:
        return 'Minta izin notifikasi';
      case null:
        return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Panel(
      color: redup ? C.paperDim.withValues(alpha: 0.5) : C.card,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(langkah.judul, style: tBody.copyWith(fontWeight: FontWeight.w700, fontSize: 15.5)),
        const SizedBox(height: 8),
        for (var i = 0; i < langkah.butir.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(
                width: 22,
                child: Text('${String.fromCharCode(97 + i)}.',
                    style: tBody.copyWith(color: C.muted, fontWeight: FontWeight.w600)),
              ),
              Expanded(child: Text(langkah.butir[i], style: tBody.copyWith(fontSize: 13.8))),
            ]),
          ),
        if (onAksi != null) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: C.ink,
                side: const BorderSide(color: C.line),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              onPressed: onAksi,
              icon: const Icon(Icons.open_in_new, size: 16),
              label: Text(_labelAksi, style: const TextStyle(fontFamily: kFont)),
            ),
          ),
        ],
      ]),
    );
  }
}
