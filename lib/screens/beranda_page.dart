import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'dompet_page.dart';
import 'tx_form.dart';

class BerandaPage extends StatelessWidget {
  final Prefs prefs;
  final List<Tx> bulanIni;
  final bool loading;
  final VoidCallback keTarget;

  const BerandaPage({
    super.key,
    required this.prefs,
    required this.bulanIni,
    required this.loading,
    required this.keTarget,
  });

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final st = nilaiHari(bulanIni, prefs, now);
    var masuk = 0, keluar = 0;
    for (final t in bulanIni) {
      if (t.masuk) {
        masuk += t.amount;
      } else if (t.keluar) {
        keluar += t.amount;
      }
    }
    final sapaan = now.hour < 11
        ? 'Selamat pagi'
        : now.hour < 15
            ? 'Selamat siang'
            : now.hour < 19
                ? 'Selamat sore'
                : 'Selamat malam';
    final nama = prefs.name.isEmpty ? '' : ', ${prefs.name.split(' ').first}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 110),
      children: [
        Text('$sapaan$nama', style: tTitle.copyWith(fontSize: 24, letterSpacing: -0.6)),
        const SizedBox(height: 2),
        Text(tglPanjang(now), style: tBody.copyWith(color: C.muted)),
        const SizedBox(height: 18),
        _HariIni(st: st, onAtur: keTarget),
        const SizedBox(height: 14),
        _PanelSaldo(prefs: prefs),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: _Angka(label: 'Masuk bulan ini', nilai: masuk, warna: C.inc)),
          const SizedBox(width: 10),
          Expanded(child: _Angka(label: 'Keluar bulan ini', nilai: keluar, warna: C.out)),
        ]),
        const SizedBox(height: 10),
        Panel(
          child: Row(children: [
            const Label('Selisih'),
            const Spacer(),
            Text(rp(masuk - keluar),
                style: numStyle(18,
                    color: masuk - keluar < 0 ? C.out : C.ink)),
          ]),
        ),
        if (prefs.monthlyIncomeTarget > 0) ...[
          const SizedBox(height: 10),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const Label('Target pemasukan'),
                const Spacer(),
                Text('${rpPendek(masuk)} / ${rpPendek(prefs.monthlyIncomeTarget)}',
                    style: numStyle(13.5, weight: FontWeight.w600)),
              ]),
              const SizedBox(height: 10),
              Meter(value: masuk / prefs.monthlyIncomeTarget, color: C.inc),
            ]),
          ),
        ],
        const SizedBox(height: 24),
        Row(children: [
          const Text('Terakhir dicatat', style: tTitle),
          const Spacer(),
          Text(bulanTahun(now), style: tBody.copyWith(color: C.muted, fontSize: 13)),
        ]),
        const SizedBox(height: 6),
        if (loading)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator(color: C.ink, strokeWidth: 2)),
          )
        else if (bulanIni.isEmpty)
          const EmptyNote('Belum ada transaksi bulan ini.\nKetuk Catat untuk mulai.')
        else
          Panel(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Column(children: [
              for (var i = 0; i < bulanIni.length && i < 8; i++) ...[
                if (i > 0) const Divider(color: C.line, height: 1),
                TxTile(tx: bulanIni[i], onTap: () => bukaFormTx(context, edit: bulanIni[i], prefs: prefs)),
              ],
            ]),
          ),
      ],
    );
  }
}

class _HariIni extends StatelessWidget {
  final DayStatus st;
  final VoidCallback onAtur;
  const _HariIni({required this.st, required this.onAtur});

  @override
  Widget build(BuildContext context) {
    final aksen = switch (st.level) {
      Level.boros => C.out,
      Level.waspada => C.warn,
      Level.irit => const Color(0xFF6FA8DC),
      Level.aman => const Color(0xFF5FBF8F),
      Level.kosong => C.muted,
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: C.ink,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Label('Keluar hari ini', color: Color(0xFFB9C0C9)),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: aksen.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(st.judul,
                style: TextStyle(
                    fontFamily: kFont,
                    color: aksen,
                    fontWeight: FontWeight.w700,
                    fontSize: 12)),
          ),
        ]),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(rp(st.spent),
                    style: numStyle(38, color: Colors.white, weight: FontWeight.w800)),
              ),
            ),
            if (st.target > 0) ...[
              const SizedBox(width: 8),
              Text('/ ${rpPendek(st.target)}',
                  style: numStyle(15, color: const Color(0xFF8E98A5), weight: FontWeight.w500)),
            ],
          ],
        ),
        const SizedBox(height: 14),
        if (st.target > 0) ...[
          _MeterTarget(ratio: st.ratio, warna: aksen),
          const SizedBox(height: 12),
        ],
        Text(st.pesan,
            style: tBody.copyWith(color: const Color(0xFFD5DAE0), fontSize: 13.5)),
        if (st.level == Level.kosong) ...[
          const SizedBox(height: 10),
          GestureDetector(
            onTap: onAtur,
            child: const Text('Atur target sekarang  →',
                style: TextStyle(
                    fontFamily: kFont,
                    color: C.warn,
                    fontWeight: FontWeight.w700)),
          ),
        ],
      ]),
    );
  }
}

/// Meteran dengan garis batas target. Bagian yang lewat target diberi warna merah.
class _MeterTarget extends StatelessWidget {
  final double ratio;
  final Color warna;
  const _MeterTarget({required this.ratio, required this.warna});

  @override
  Widget build(BuildContext context) {
    final skala = ratio > 1 ? ratio : 1.0;
    return LayoutBuilder(builder: (context, c) {
      final w = c.maxWidth;
      final batas = w / skala;
      final isi = (w * (ratio / skala)).clamp(0.0, w);
      return SizedBox(
        height: 14,
        child: Stack(clipBehavior: Clip.none, children: [
          Positioned(
            left: 0,
            right: 0,
            top: 3,
            height: 8,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          Positioned(
            left: 0,
            top: 3,
            height: 8,
            width: isi.toDouble(),
            child: Container(
              decoration: BoxDecoration(
                color: warna,
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
          if (ratio > 1)
            Positioned(
              left: batas - 1,
              top: 0,
              width: 2,
              height: 14,
              child: const ColoredBox(color: Colors.white),
            ),
        ]),
      );
    });
  }
}

class _PanelSaldo extends StatelessWidget {
  final Prefs prefs;
  const _PanelSaldo({required this.prefs});

  Future<void> _editSaldo(BuildContext context, String nama, int sekarang) async {
    final v = await mintaNominal(
      context,
      judul: 'Sesuaikan saldo $nama',
      awal: sekarang.abs(),
      catatan: 'Ubah jika saldo di aplikasi berbeda dengan saldo sebenarnya.',
    );
    if (v != null) await Repo.setSaldo(nama, v);
  }

  @override
  Widget build(BuildContext context) {
    final dompet = prefs.dompetSaldo;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Label('Saldo dompet'),
          const Spacer(),
          GestureDetector(
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const DompetPage())),
            child: const Text('Atur bank & saldo →',
                style: TextStyle(
                    fontFamily: kFont,
                    fontSize: 12.5,
                    color: C.ink,
                    fontWeight: FontWeight.w700)),
          ),
        ]),
        if (dompet.isEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Belum ada saldo dompet diisi. Ketuk "Atur bank & saldo" untuk mengisi saldo awal (misal Tunai, SeaBank, BCA) supaya berubah otomatis.',
            style: tBody.copyWith(fontSize: 13, color: C.muted),
          ),
        ] else ...[
          const SizedBox(height: 6),
          Text(rp(prefs.totalSaldo),
              style: numStyle(22,
                  color: prefs.totalSaldo < 0 ? C.out : C.ink,
                  weight: FontWeight.w800)),
          const SizedBox(height: 10),
          SizedBox(
            height: 66,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: dompet.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final d = dompet[i];
                final s = prefs.saldo[d] ?? 0;
                return InkWell(
                  onTap: () => _editSaldo(context, d, s),
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: C.paper,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: C.line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(d,
                            style: tBody.copyWith(
                                fontSize: 12,
                                color: C.muted,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(rp(s),
                            style: numStyle(14.5,
                                color: s < 0 ? C.out : C.ink,
                                weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ]),
    );
  }
}

class _Angka extends StatelessWidget {
  final String label;
  final int nilai;
  final Color warna;
  const _Angka({required this.label, required this.nilai, required this.warna});

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: warna, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(child: Label(label)),
        ]),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(rp(nilai), style: numStyle(20, color: warna)),
        ),
      ]),
    );
  }
}
