import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Pengaturan daftar bank/dompet (tampilkan atau sembunyikan) dan saldo awal/terkini.
class DompetPage extends StatefulWidget {
  const DompetPage({super.key});

  @override
  State<DompetPage> createState() => _DompetPageState();
}

enum _FilterDompet { semua, tampil, tersembunyi }

class _DompetPageState extends State<DompetPage> {
  final _cari = TextEditingController();
  _FilterDompet _filter = _FilterDompet.semua;

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  Future<void> _aturSaldo(String nama, int? sekarang) async {
    final c = TextEditingController(
        text: sekarang != null ? ribuan(sekarang.abs()) : '');
    var minus = (sekarang ?? 0) < 0;
    final hasil = await showDialog<({int? nilai, bool hapus})>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          backgroundColor: C.paper,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: Text('Saldo $nama', style: tTitle.copyWith(fontSize: 18)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Field(
              controller: c,
              label: 'Saldo sekarang',
              hint: '0',
              autofocus: true,
              keyboard: TextInputType.number,
              formatters: [RibuanFormatter()],
              prefixText: minus ? '-Rp ' : 'Rp ',
              style: numStyle(18),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Checkbox(
                value: minus,
                activeColor: C.ink,
                onChanged: (v) => setS(() => minus = v ?? false),
              ),
              Expanded(
                child: Text('Saldo negatif (utang / paylater)',
                    style: tBody.copyWith(fontSize: 13)),
              ),
            ]),
            Text(
              'Setelah diisi, saldo akan berubah otomatis setiap ada transaksi atau notifikasi dari $nama.',
              style: tBody.copyWith(fontSize: 12, color: C.muted),
            ),
          ]),
          actions: [
            if (sekarang != null)
              TextButton(
                onPressed: () => Navigator.pop(ctx, (nilai: null, hapus: true)),
                child: const Text('Hapus saldo',
                    style: TextStyle(color: C.out)),
              ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: C.muted)),
            ),
            TextButton(
              onPressed: () {
                final v = angka(c.text);
                Navigator.pop(ctx, (nilai: minus ? -v : v, hapus: false));
              },
              child: const Text('Simpan',
                  style: TextStyle(color: C.ink, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
    );
    if (hasil == null) return;
    if (hasil.hapus) {
      await Repo.hapusSaldo(nama);
      if (mounted) toast(context, 'Saldo $nama tidak dilacak lagi.');
    } else if (hasil.nilai != null) {
      await Repo.setSaldo(nama, hasil.nilai!);
      if (mounted) toast(context, 'Saldo $nama diatur ke ${rp(hasil.nilai!)}.');
    }
  }

  Future<void> _toggleTampil(Prefs p, String nama, bool tampil) async {
    final baru = Set<String>.from(p.shownWallets);
    if (tampil) {
      baru.add(nama);
    } else {
      baru.remove(nama);
    }
    await Repo.setDompetTampil(baru);
  }

  Future<void> _tambahCustom() async {
    final c = TextEditingController();
    final nama = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: C.paper,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Tambah dompet sendiri', style: tTitle.copyWith(fontSize: 18)),
        content: Field(
          controller: c,
          label: 'Nama bank atau dompet',
          hint: 'Misal: Tabungan Emas, Kas Usaha',
          autofocus: true,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal', style: TextStyle(color: C.muted))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, c.text.trim()),
              child: const Text('Tambah',
                  style: TextStyle(color: C.ink, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (nama == null || nama.isEmpty) return;
    await Repo.tambahDompetSendiri(nama);
    if (mounted) toast(context, '$nama ditambahkan.');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.paper,
        surfaceTintColor: Colors.transparent,
        title: Text('Bank, dompet & saldo', style: tTitle.copyWith(fontSize: 19)),
        actions: [
          IconButton(
            tooltip: 'Tambah dompet sendiri',
            onPressed: _tambahCustom,
            icon: const Icon(Icons.add, color: C.ink),
          ),
        ],
      ),
      body: StreamBuilder<Prefs>(
        stream: Repo.prefs(),
        builder: (context, snap) {
          final p = snap.data ?? const Prefs();
          final q = _cari.text.trim().toLowerCase();

          final perJenis = <String, List<String>>{};
          for (final d in kSemuaDompet) {
            final tampil = p.shownWallets.contains(d.nama);
            if (_filter == _FilterDompet.tampil && !tampil) continue;
            if (_filter == _FilterDompet.tersembunyi && tampil) continue;
            if (q.isNotEmpty &&
                !d.nama.toLowerCase().contains(q) &&
                !d.jenis.toLowerCase().contains(q)) {
              continue;
            }
            perJenis.putIfAbsent(d.jenis, () => []).add(d.nama);
          }

          final customCocok = p.customWallets.where((n) {
            if (_filter == _FilterDompet.tersembunyi) return false;
            return q.isEmpty || n.toLowerCase().contains(q);
          }).toList();

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                children: [
                  Panel(
                    color: C.ink,
                    border: C.ink,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Label('Total saldo dompet aktif',
                            color: Color(0xFFB9C0C9)),
                        const SizedBox(height: 6),
                        Text(rp(p.totalSaldo),
                            style: numStyle(28,
                                color: Colors.white, weight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text(
                          'Aktifkan bank/dompet yang kamu pakai dan sembunyikan sisanya. '
                          'Ketuk nominal untuk mengatur saldo awal atau menyesuaikan saldo.',
                          style: tBody.copyWith(
                              color: const Color(0xFFD5DAE0), fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _cari,
                    onChanged: (_) => setState(() {}),
                    style: tBody.copyWith(fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Cari bank atau e-wallet (misal BCA, SeaBank, bjb)...',
                      hintStyle: tBody.copyWith(color: C.muted, fontSize: 14),
                      prefixIcon: const Icon(Icons.search, color: C.muted, size: 20),
                      suffixIcon: q.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 18, color: C.muted),
                              onPressed: () {
                                _cari.clear();
                                setState(() {});
                              },
                            ),
                      isDense: true,
                      filled: true,
                      fillColor: C.card,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: C.line)),
                      focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(color: C.ink)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    Pill(
                      text: 'Semua (${kSemuaDompet.length})',
                      selected: _filter == _FilterDompet.semua,
                      onTap: () => setState(() => _filter = _FilterDompet.semua),
                    ),
                    Pill(
                      text: 'Tampil (${p.shownWallets.length})',
                      selected: _filter == _FilterDompet.tampil,
                      onTap: () => setState(() => _filter = _FilterDompet.tampil),
                    ),
                    Pill(
                      text: 'Tersembunyi (${p.hiddenWallets.length})',
                      selected: _filter == _FilterDompet.tersembunyi,
                      onTap: () =>
                          setState(() => _filter = _FilterDompet.tersembunyi),
                    ),
                  ]),
                  if (customCocok.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    const Label('Dompet buatan sendiri'),
                    const SizedBox(height: 8),
                    Panel(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 4),
                      child: Column(children: [
                        for (var i = 0; i < customCocok.length; i++) ...[
                          if (i > 0) const Divider(color: C.line, height: 1),
                          _BarisDompet(
                            nama: customCocok[i],
                            saldo: p.saldo[customCocok[i]],
                            tampil: true,
                            bisaHapus: true,
                            onEditSaldo: () =>
                                _aturSaldo(customCocok[i], p.saldo[customCocok[i]]),
                            onHapus: () => Repo.hapusDompetSendiri(customCocok[i]),
                          ),
                        ],
                      ]),
                    ),
                  ],
                  for (final jenis in kUrutanJenis)
                    if ((perJenis[jenis] ?? const []).isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Label('$jenis (${perJenis[jenis]!.length})'),
                      const SizedBox(height: 8),
                      Panel(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 4),
                        child: Column(children: [
                          for (var i = 0; i < perJenis[jenis]!.length; i++) ...[
                            if (i > 0) const Divider(color: C.line, height: 1),
                            Builder(builder: (_) {
                              final nama = perJenis[jenis]![i];
                              final tampil = p.shownWallets.contains(nama);
                              return _BarisDompet(
                                nama: nama,
                                saldo: p.saldo[nama],
                                tampil: tampil,
                                onToggle: (v) => _toggleTampil(p, nama, v),
                                onEditSaldo: () => _aturSaldo(nama, p.saldo[nama]),
                              );
                            }),
                          ],
                        ]),
                      ),
                    ],
                  if (perJenis.isEmpty && customCocok.isEmpty)
                    const EmptyNote('Tidak ada bank atau dompet yang cocok.'),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _BarisDompet extends StatelessWidget {
  final String nama;
  final int? saldo;
  final bool tampil;
  final bool bisaHapus;
  final ValueChanged<bool>? onToggle;
  final VoidCallback onEditSaldo;
  final VoidCallback? onHapus;

  const _BarisDompet({
    required this.nama,
    required this.saldo,
    required this.tampil,
    this.bisaHapus = false,
    this.onToggle,
    required this.onEditSaldo,
    this.onHapus,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(
          child: InkWell(
            onTap: onEditSaldo,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    nama,
                    style: tBody.copyWith(
                      fontWeight: FontWeight.w600,
                      color: tampil ? C.ink : C.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    saldo == null ? 'Ketuk untuk isi saldo' : 'Saldo: ${rp(saldo!)}',
                    style: saldo == null
                        ? tBody.copyWith(fontSize: 12, color: C.muted)
                        : numStyle(12.5,
                            color: saldo! < 0 ? C.out : C.inc,
                            weight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (bisaHapus)
          IconButton(
            tooltip: 'Hapus',
            onPressed: onHapus,
            icon: const Icon(Icons.delete_outline, size: 20, color: C.out),
          )
        else if (onToggle != null)
          Switch(
            value: tampil,
            onChanged: onToggle,
            activeTrackColor: C.ink,
          ),
      ]),
    );
  }
}
