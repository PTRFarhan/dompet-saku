import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'tx_form.dart';

class RiwayatPage extends StatefulWidget {
  final Prefs prefs;
  const RiwayatPage({super.key, this.prefs = const Prefs()});

  @override
  State<RiwayatPage> createState() => _RiwayatPageState();
}

enum _Filter { semua, keluar, masuk, transfer }

class _RiwayatPageState extends State<RiwayatPage> {
  late DateTime _bulan;
  late Stream<List<Tx>> _stream;
  _Filter _f = _Filter.semua;

  @override
  void initState() {
    super.initState();
    _set(awalBulan(DateTime.now()));
  }

  void _set(DateTime b) {
    _bulan = b;
    _stream = Repo.txRange(b, bulanDepan(b));
  }

  void _geser(int n) {
    final b = DateTime(_bulan.year, _bulan.month + n);
    if (b.isAfter(awalBulan(DateTime.now()))) return;
    setState(() => _set(b));
  }

  @override
  Widget build(BuildContext context) {
    final bisaMaju = DateTime(_bulan.year, _bulan.month + 1)
        .isBefore(DateTime.now().add(const Duration(days: 1)));
    return StreamBuilder<List<Tx>>(
      stream: _stream,
      builder: (context, snap) {
        final semua = snap.data ?? const <Tx>[];
        var masuk = 0, keluar = 0;
        for (final t in semua) {
          if (t.masuk) {
            masuk += t.amount;
          } else if (t.keluar) {
            keluar += t.amount;
          }
        }
        final list = semua.where((t) {
          switch (_f) {
            case _Filter.semua:
              return true;
            case _Filter.keluar:
              return t.keluar;
            case _Filter.masuk:
              return t.masuk;
            case _Filter.transfer:
              return t.transfer;
          }
        }).toList();

        // Kelompokkan per hari.
        final grup = <DateTime, List<Tx>>{};
        for (final t in list) {
          grup.putIfAbsent(awalHari(t.date), () => []).add(t);
        }

        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
          children: [
            Row(children: [
              IconButton(
                onPressed: () => _geser(-1),
                icon: const Icon(Icons.chevron_left, color: C.ink),
              ),
              Expanded(
                child: Text(bulanTahun(_bulan),
                    textAlign: TextAlign.center, style: tTitle),
              ),
              IconButton(
                onPressed: bisaMaju ? () => _geser(1) : null,
                icon: Icon(Icons.chevron_right, color: bisaMaju ? C.ink : C.line),
              ),
            ]),
            const SizedBox(height: 8),
            Panel(
              child: Row(children: [
                Expanded(child: _Ringkas('Masuk', masuk, C.inc)),
                Container(width: 1, height: 34, color: C.line),
                Expanded(child: _Ringkas('Keluar', keluar, C.out)),
                Container(width: 1, height: 34, color: C.line),
                Expanded(
                    child: _Ringkas('Selisih', masuk - keluar,
                        masuk - keluar < 0 ? C.out : C.ink)),
              ]),
            ),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              Pill(
                  text: 'Semua',
                  selected: _f == _Filter.semua,
                  onTap: () => setState(() => _f = _Filter.semua)),
              Pill(
                  text: 'Keluar',
                  selected: _f == _Filter.keluar,
                  activeColor: C.out,
                  onTap: () => setState(() => _f = _Filter.keluar)),
              Pill(
                  text: 'Masuk',
                  selected: _f == _Filter.masuk,
                  activeColor: C.inc,
                  onTap: () => setState(() => _f = _Filter.masuk)),
              Pill(
                  text: 'Pindah saldo',
                  selected: _f == _Filter.transfer,
                  activeColor: C.ink,
                  onTap: () => setState(() => _f = _Filter.transfer)),
            ]),
            const SizedBox(height: 14),
            if (!snap.hasData)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Center(
                    child: CircularProgressIndicator(color: C.ink, strokeWidth: 2)),
              )
            else if (grup.isEmpty)
              const EmptyNote('Tidak ada transaksi di bulan ini.')
            else
              for (final e in grup.entries) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                  child: Row(children: [
                    Text(tglHari(e.key),
                        style: tBody.copyWith(fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(_totalHari(e.value),
                        style: numStyle(13, color: C.muted, weight: FontWeight.w500)),
                  ]),
                ),
                Panel(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                  child: Column(children: [
                    for (var i = 0; i < e.value.length; i++) ...[
                      if (i > 0) const Divider(color: C.line, height: 1),
                      TxTile(
                        tx: e.value[i],
                        onTap: () => bukaFormTx(context, edit: e.value[i], prefs: widget.prefs),
                      ),
                    ],
                  ]),
                ),
              ],
          ],
        );
      },
    );
  }

  String _totalHari(List<Tx> l) {
    var net = 0;
    for (final t in l) {
      if (t.masuk) {
        net += t.amount;
      } else if (t.keluar) {
        net -= t.amount;
      }
    }
    return '${net >= 0 ? '+' : '−'}${rp(net.abs())}';
  }
}

class _Ringkas extends StatelessWidget {
  final String label;
  final int nilai;
  final Color warna;
  const _Ringkas(this.label, this.nilai, this.warna);

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Label(label),
      const SizedBox(height: 4),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(rpPendek(nilai), style: numStyle(15, color: warna)),
      ),
    ]);
  }
}
