import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../native.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TargetPage extends StatefulWidget {
  final Prefs prefs;
  final List<Tx> bulanIni;
  const TargetPage({super.key, required this.prefs, required this.bulanIni});

  @override
  State<TargetPage> createState() => _TargetPageState();
}

class _TargetPageState extends State<TargetPage> {
  late final Stream<List<Goal>> _goals = Repo.goals();

  Future<void> _simpan(Map<String, dynamic> m) async {
    await Repo.savePrefs(m);
    Native.checkBudget();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.prefs;
    var masuk = 0;
    for (final t in widget.bulanIni) {
      if (t.masuk) masuk += t.amount;
    }
    final st = nilaiHari(widget.bulanIni, p, DateTime.now());

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
      children: [
        Text('Target', style: tTitle.copyWith(fontSize: 26, letterSpacing: -0.6)),
        const SizedBox(height: 4),
        Text('Batas jajan harian, target pemasukan, dan tabungan.',
            style: tBody.copyWith(color: C.muted)),
        const SizedBox(height: 18),

        // Target pengeluaran harian
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Label('Pengeluaran harian'),
              const Spacer(),
              _UbahLink(onTap: () async {
                final v = await mintaNominal(context,
                    judul: 'Target pengeluaran harian',
                    awal: p.dailyExpenseTarget,
                    catatan: 'Pengeluaran kategori Tabungan tidak ikut dihitung.');
                if (v != null) _simpan({'dailyExpenseTarget': v});
              }),
            ]),
            const SizedBox(height: 6),
            Text(p.dailyExpenseTarget > 0 ? rp(p.dailyExpenseTarget) : 'Belum diatur',
                style: numStyle(26,
                    color: p.dailyExpenseTarget > 0 ? C.ink : C.muted)),
            if (p.dailyExpenseTarget > 0) ...[
              const SizedBox(height: 10),
              Meter(
                value: st.ratio,
                color: st.level == Level.boros
                    ? C.out
                    : st.level == Level.waspada
                        ? C.warn
                        : C.inc,
              ),
              const SizedBox(height: 6),
              Text('Hari ini ${rp(st.spent)} (${(st.ratio * 100).round()}%)',
                  style: tBody.copyWith(fontSize: 13, color: C.muted)),
            ],
            const SizedBox(height: 16),
            const Divider(color: C.line, height: 1),
            const SizedBox(height: 14),
            _Saklar(
              judul: 'Peringatan boros',
              isi: 'Beri tahu saat pengeluaran mencapai ${p.warnPercent}% dan saat lewat target.',
              nilai: p.notifyBoros,
              onChanged: (v) => _simpan({'notifyBoros': v}),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final v in [70, 80, 90])
                Pill(
                  text: 'di $v%',
                  selected: p.warnPercent == v,
                  activeColor: C.warn,
                  onTap: () => _simpan({'warnPercent': v}),
                ),
            ]),
            const SizedBox(height: 16),
            _Saklar(
              judul: 'Peringatan terlalu irit',
              isi: 'Dicek pukul 20.00. Beri tahu jika pengeluaran hari itu di bawah ${p.iritPercent}% target.',
              nilai: p.notifyIrit,
              onChanged: (v) => _simpan({'notifyIrit': v}),
            ),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: [
              for (final v in [20, 30, 40, 50])
                Pill(
                  text: '< $v%',
                  selected: p.iritPercent == v,
                  activeColor: const Color(0xFF3F6E9A),
                  onTap: () => _simpan({'iritPercent': v}),
                ),
            ]),
          ]),
        ),
        const SizedBox(height: 12),

        // Target pemasukan bulanan
        Panel(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Label('Pemasukan per bulan'),
              const Spacer(),
              _UbahLink(onTap: () async {
                final v = await mintaNominal(context,
                    judul: 'Target pemasukan bulanan',
                    awal: p.monthlyIncomeTarget,
                    catatan: 'Kamu akan diberi tahu saat target ini tercapai.');
                if (v != null) _simpan({'monthlyIncomeTarget': v});
              }),
            ]),
            const SizedBox(height: 6),
            Text(p.monthlyIncomeTarget > 0 ? rp(p.monthlyIncomeTarget) : 'Belum diatur',
                style: numStyle(26,
                    color: p.monthlyIncomeTarget > 0 ? C.ink : C.muted)),
            if (p.monthlyIncomeTarget > 0) ...[
              const SizedBox(height: 10),
              Meter(value: masuk / p.monthlyIncomeTarget, color: C.inc),
              const SizedBox(height: 6),
              Text(
                  masuk >= p.monthlyIncomeTarget
                      ? 'Tercapai. Bulan ini masuk ${rp(masuk)}.'
                      : 'Bulan ini ${rp(masuk)}, kurang ${rp(p.monthlyIncomeTarget - masuk)}.',
                  style: tBody.copyWith(fontSize: 13, color: C.muted)),
            ],
          ]),
        ),
        const SizedBox(height: 12),

        // Anggaran per kategori
        _AnggaranKategori(prefs: p, bulanIni: widget.bulanIni),
        const SizedBox(height: 26),

        // Tabungan
        Row(children: [
          const Text('Tabungan', style: tTitle),
          const Spacer(),
          TextButton.icon(
            onPressed: () => _tambahGoal(context),
            icon: const Icon(Icons.add, color: C.ink, size: 18),
            label: const Text('Tambah',
                style: TextStyle(
                    fontFamily: kFont, color: C.ink, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 6),
        StreamBuilder<List<Goal>>(
          stream: _goals,
          builder: (context, s) {
            final goals = s.data ?? const <Goal>[];
            if (!s.hasData) {
              return const Padding(
                padding: EdgeInsets.all(20),
                child: Center(child: CircularProgressIndicator(color: C.ink, strokeWidth: 2)),
              );
            }
            if (goals.isEmpty) {
              return const EmptyNote(
                  'Belum ada target tabungan.\nMisal: laptop baru, dana darurat, mudik.',
                  icon: Icons.savings_outlined);
            }
            return Column(children: [
              for (final g in goals) ...[
                _GoalCard(goal: g),
                const SizedBox(height: 10),
              ],
            ]);
          },
        ),
      ],
    );
  }

  Future<void> _tambahGoal(BuildContext context) async {
    final nama = TextEditingController();
    final nominal = TextEditingController();
    DateTime? deadline;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        return AlertDialog(
          backgroundColor: C.paper,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Target tabungan baru', style: tTitle.copyWith(fontSize: 18)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Field(controller: nama, label: 'Nama', hint: 'Misal: Laptop', autofocus: true),
              const SizedBox(height: 12),
              Field(
                controller: nominal,
                label: 'Target',
                hint: '0',
                prefixText: 'Rp ',
                keyboard: TextInputType.number,
                formatters: [RibuanFormatter()],
              ),
              const SizedBox(height: 12),
              Panel(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                onTap: () async {
                  final d = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now().add(const Duration(days: 30)),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 3650)),
                  );
                  if (d != null) setD(() => deadline = d);
                },
                child: Row(children: [
                  const Icon(Icons.event_outlined, size: 18, color: C.inkSoft),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                        deadline == null ? 'Tenggat (opsional)' : tglSedang(deadline!),
                        style: tBody.copyWith(
                            color: deadline == null ? C.muted : C.ink)),
                  ),
                ]),
              ),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal', style: TextStyle(color: C.muted))),
            TextButton(
              onPressed: () {
                final t = angka(nominal.text);
                if (nama.text.trim().isEmpty || t <= 0) return;
                Repo.addGoal(nama.text.trim(), t, deadline);
                Navigator.pop(ctx);
              },
              child: const Text('Simpan',
                  style: TextStyle(color: C.ink, fontWeight: FontWeight.w700)),
            ),
          ],
        );
      }),
    );
  }
}

class _UbahLink extends StatelessWidget {
  final VoidCallback onTap;
  const _UbahLink({required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: const Text('Ubah',
            style: TextStyle(
                fontFamily: kFont, color: C.inkSoft, fontWeight: FontWeight.w700)),
      );
}

class _Saklar extends StatelessWidget {
  final String judul;
  final String isi;
  final bool nilai;
  final ValueChanged<bool> onChanged;
  const _Saklar(
      {required this.judul, required this.isi, required this.nilai, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(judul, style: tBody.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(isi, style: tBody.copyWith(fontSize: 12.5, color: C.muted)),
        ]),
      ),
      Switch(
        value: nilai,
        onChanged: onChanged,
        activeTrackColor: C.ink,
      ),
    ]);
  }
}

class _GoalCard extends StatelessWidget {
  final Goal goal;
  const _GoalCard({required this.goal});

  Future<void> _setor(BuildContext context, bool ambil) async {
    final c = TextEditingController();
    var catat = true;
    final r = await showDialog<int>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
        return AlertDialog(
          backgroundColor: C.paper,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text(ambil ? 'Ambil dari ${goal.name}' : 'Tabung ke ${goal.name}',
              style: tTitle.copyWith(fontSize: 18)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Field(
              controller: c,
              label: 'Nominal',
              hint: '0',
              prefixText: 'Rp ',
              autofocus: true,
              keyboard: TextInputType.number,
              formatters: [RibuanFormatter()],
              style: numStyle(18),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: catat,
              onChanged: (v) => setD(() => catat = v ?? true),
              contentPadding: EdgeInsets.zero,
              activeColor: C.ink,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(
                  ambil ? 'Catat sebagai pemasukan' : 'Catat sebagai pengeluaran (kategori Tabungan)',
                  style: tBody.copyWith(fontSize: 13.5)),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal', style: TextStyle(color: C.muted))),
            TextButton(
                onPressed: () => Navigator.pop(ctx, angka(c.text)),
                child: const Text('Simpan',
                    style: TextStyle(color: C.ink, fontWeight: FontWeight.w700))),
          ],
        );
      }),
    );
    if (r == null || r <= 0) return;
    final amount = ambil ? -r : r;
    final sebelum = goal.tercapai;
    await Repo.setorGoal(goal, amount, catatTransaksi: catat);
    if (!context.mounted) return;
    if (!ambil && !sebelum && goal.saved + r >= goal.target) {
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: C.paper,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Target tercapai', style: tTitle.copyWith(fontSize: 18)),
          content: Text(
              'Tabungan ${goal.name} sudah mencapai ${rp(goal.target)}. Mantap, konsisten itu hasilnya.',
              style: tBody),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Oke', style: TextStyle(color: C.ink, fontWeight: FontWeight.w700))),
          ],
        ),
      );
    } else {
      toast(context, ambil ? 'Diambil ${rp(r)}' : 'Ditabung ${rp(r)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = goal;
    String? sisaHari;
    if (g.deadline != null && !g.tercapai) {
      final h = g.deadline!.difference(awalHari(DateTime.now())).inDays;
      if (h >= 0) {
        final perHari = h == 0 ? (g.target - g.saved) : ((g.target - g.saved) / h).ceil();
        sisaHari = '$h hari lagi · sekitar ${rp(perHari)}/hari';
      } else {
        sisaHari = 'Lewat tenggat';
      }
    }
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: Text(g.name, style: tBody.copyWith(fontWeight: FontWeight.w700, fontSize: 16)),
          ),
          if (g.tercapai)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: C.inc.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('Tercapai',
                  style: TextStyle(
                      fontFamily: kFont, color: C.inc, fontSize: 12, fontWeight: FontWeight.w700)),
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_horiz, color: C.muted),
            color: C.card,
            onSelected: (v) async {
              if (v == 'ambil') _setor(context, true);
              if (v == 'hapus') {
                final ok = await konfirmasi(context, 'Hapus ${g.name}?',
                    'Target tabungan ini dihapus. Transaksi yang sudah tercatat tidak ikut terhapus.');
                if (ok) Repo.deleteGoal(g.id);
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'ambil', child: Text('Ambil dana')),
              PopupMenuItem(value: 'hapus', child: Text('Hapus target')),
            ],
          ),
        ]),
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(rp(g.saved), style: numStyle(22)),
            const SizedBox(width: 6),
            Text('dari ${rp(g.target)}',
                style: numStyle(13, color: C.muted, weight: FontWeight.w500)),
          ],
        ),
        const SizedBox(height: 10),
        Meter(value: g.progress, color: g.tercapai ? C.inc : C.warn),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: Text(
              sisaHari ?? '${(g.progress * 100).round()}% terkumpul',
              style: tBody.copyWith(fontSize: 12.5, color: C.muted),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: C.ink,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () => _setor(context, false),
            child: const Text('Tabung',
                style: TextStyle(fontFamily: kFont, fontWeight: FontWeight.w600)),
          ),
        ]),
      ]),
    );
  }
}


class _AnggaranKategori extends StatelessWidget {
  final Prefs prefs;
  final List<Tx> bulanIni;
  const _AnggaranKategori({required this.prefs, required this.bulanIni});

  @override
  Widget build(BuildContext context) {
    final pakai = <String, int>{};
    for (final t in bulanIni) {
      if (!t.keluar) continue;
      pakai[t.category] = (pakai[t.category] ?? 0) + t.amount;
    }
    final now = DateTime.now();
    final hariSebulan = bulanDepan(now).subtract(const Duration(days: 1)).day;
    final kats = katKeluar.map((k) => k.nama).where((k) => k != kTabungan).toList();
    final total = prefs.categoryBudgets.values.fold<int>(0, (a, b) => a + b);

    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Label('Anggaran per kategori (bulanan)'),
          const Spacer(),
          if (total > 0) Text(rpPendek(total), style: numStyle(13, weight: FontWeight.w600)),
        ]),
        const SizedBox(height: 4),
        Text(
          'Ketuk kategori untuk mengatur. Asisten juga bisa mengusulkan anggaran dari pola belanjamu, '
          'dan baru berlaku setelah kamu setujui.',
          style: tBody.copyWith(fontSize: 12.5, color: C.muted),
        ),
        const SizedBox(height: 8),
        for (final k in kats)
          InkWell(
            onTap: () async {
              final v = await mintaNominal(context,
                  judul: 'Anggaran $k per bulan',
                  awal: prefs.categoryBudgets[k] ?? 0,
                  catatan: 'Isi 0 untuk menghapus anggaran kategori ini.');
              if (v != null) Repo.setAnggaranKategori(k, v);
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: _BarisKategori(
                nama: k,
                ikon: ikonKategori(k, false),
                pakai: pakai[k] ?? 0,
                anggaran: prefs.categoryBudgets[k] ?? 0,
                proyeksi: ((pakai[k] ?? 0) / now.day * hariSebulan).round(),
              ),
            ),
          ),
      ]),
    );
  }
}

class _BarisKategori extends StatelessWidget {
  final String nama;
  final IconData ikon;
  final int pakai;
  final int anggaran;
  final int proyeksi;
  const _BarisKategori({
    required this.nama,
    required this.ikon,
    required this.pakai,
    required this.anggaran,
    required this.proyeksi,
  });

  @override
  Widget build(BuildContext context) {
    final lewat = anggaran > 0 && pakai > anggaran;
    final bakalLewat = anggaran > 0 && !lewat && proyeksi > anggaran;
    final warna = lewat ? C.out : bakalLewat ? C.warn : C.inc;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(ikon, size: 17, color: C.inkSoft),
        const SizedBox(width: 8),
        Expanded(child: Text(nama, style: tBody.copyWith(fontWeight: FontWeight.w600))),
        Text(
          anggaran > 0 ? '${rpPendek(pakai)} / ${rpPendek(anggaran)}' : '${rpPendek(pakai)} · atur',
          style: numStyle(12.5, color: anggaran > 0 ? C.ink : C.muted, weight: FontWeight.w500),
        ),
      ]),
      if (anggaran > 0) ...[
        const SizedBox(height: 6),
        Meter(value: pakai / anggaran, color: warna, height: 6),
        if (lewat || bakalLewat) ...[
          const SizedBox(height: 4),
          Text(
            lewat
                ? 'Lewat ${rp(pakai - anggaran)}'
                : 'Diperkirakan habis sebelum akhir bulan (proyeksi ${rpPendek(proyeksi)})',
            style: tBody.copyWith(fontSize: 11.5, color: warna),
          ),
        ],
      ],
    ]);
  }
}
