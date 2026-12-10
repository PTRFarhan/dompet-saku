import 'dart:async';

import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../native.dart';
import '../repo.dart';
import '../theme.dart';
import 'akun_page.dart';
import 'asisten_page.dart';
import 'beranda_page.dart';
import 'riwayat_page.dart';
import 'target_page.dart';
import 'tx_form.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  late final Stream<Prefs> _prefs;
  late Stream<List<Tx>> _bulanIni;
  late DateTime _bulan;
  StreamSubscription<List<NotifRule>>? _aturanSub;

  @override
  void initState() {
    super.initState();
    _prefs = Repo.prefs();
    _bulan = awalBulan(DateTime.now());
    _bulanIni = Repo.txRange(_bulan, bulanDepan(_bulan));
    if (Native.android) {
      _aturanSub = Repo.aturan().listen(
        (rules) => Native.syncRules(rules),
        onError: (_) {},
      );
    }
    Repo.bersihkanNotifLog().catchError((_) {});
  }

  @override
  void dispose() {
    _aturanSub?.cancel();
    super.dispose();
  }

  /// Jika aplikasi dibiarkan terbuka sampai ganti bulan, stream ikut diganti.
  void _cekGantiBulan() {
    final b = awalBulan(DateTime.now());
    if (b != _bulan) {
      _bulan = b;
      _bulanIni = Repo.txRange(_bulan, bulanDepan(_bulan));
    }
  }

  @override
  Widget build(BuildContext context) {
    _cekGantiBulan();
    return StreamBuilder<Prefs>(
      stream: _prefs,
      builder: (context, ps) {
        final prefs = ps.data ?? const Prefs();
        return StreamBuilder<List<Tx>>(
          stream: _bulanIni,
          builder: (context, ts) {
            final list = ts.data ?? const <Tx>[];
            final loading = !ts.hasData && !ts.hasError;
            final pages = [
              BerandaPage(prefs: prefs, bulanIni: list, loading: loading,
                  keTarget: () => setState(() => _tab = 3)),
              RiwayatPage(prefs: prefs),
              AsistenPage(prefs: prefs),
              TargetPage(prefs: prefs, bulanIni: list),
              AkunPage(prefs: prefs),
            ];
            return Scaffold(
              body: SafeArea(
                bottom: false,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: IndexedStack(index: _tab, children: pages),
                  ),
                ),
              ),
              floatingActionButton: _tab <= 1
                  ? _CatatButton(onTap: () => bukaFormTx(context, prefs: prefs))
                  : null,
              bottomNavigationBar: _NavBar(
                index: _tab,
                onTap: (i) => setState(() => _tab = i),
              ),
            );
          },
        );
      },
    );
  }
}

class _CatatButton extends StatelessWidget {
  final VoidCallback onTap;
  const _CatatButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: C.ink,
      shape: const StadiumBorder(),
      elevation: 3,
      shadowColor: C.ink.withValues(alpha: 0.4),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.add, color: Colors.white, size: 20),
            SizedBox(width: 6),
            Text('Catat',
                style: TextStyle(
                    fontFamily: kFont,
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15)),
          ]),
        ),
      ),
    );
  }
}

class _NavBar extends StatelessWidget {
  final int index;
  final ValueChanged<int> onTap;
  const _NavBar({required this.index, required this.onTap});

  static const _items = [
    (Icons.space_dashboard_outlined, 'Beranda'),
    (Icons.receipt_long_outlined, 'Riwayat'),
    (Icons.forum_outlined, 'Asisten'),
    (Icons.flag_outlined, 'Target'),
    (Icons.person_outline, 'Akun'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: C.card,
        border: Border(top: BorderSide(color: C.line)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Row(children: [
              for (var i = 0; i < _items.length; i++)
                Expanded(
                  child: InkWell(
                    onTap: () => onTap(i),
                    child: Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 8),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Icon(_items[i].$1,
                            size: 22, color: i == index ? C.ink : C.muted),
                        const SizedBox(height: 3),
                        Text(_items[i].$2,
                            style: TextStyle(
                              fontFamily: kFont,
                              fontSize: 11.5,
                              fontWeight:
                                  i == index ? FontWeight.w700 : FontWeight.w500,
                              color: i == index ? C.ink : C.muted,
                            )),
                        const SizedBox(height: 4),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: i == index ? 18 : 0,
                          height: 3,
                          decoration: BoxDecoration(
                            color: C.warn,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
            ]),
          ),
        ),
      ),
    );
  }
}
