import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../native.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'dompet_page.dart';

/// Lembar isian transaksi. Kirim [edit] untuk mengubah transaksi lama.
Future<void> bukaFormTx(BuildContext context,
    {Tx? edit, bool masuk = false, Prefs? prefs}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: C.paper,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _TxForm(edit: edit, masukAwal: masuk, prefs: prefs),
  );
}

class _TxForm extends StatefulWidget {
  final Tx? edit;
  final bool masukAwal;
  final Prefs? prefs;
  const _TxForm({this.edit, this.masukAwal = false, this.prefs});

  @override
  State<_TxForm> createState() => _TxFormState();
}

class _TxFormState extends State<_TxForm> {
  late String _type; // 'expense', 'income', 'transfer'
  late String _kat;
  late String _dompet;
  late String _keDompet;
  late DateTime _tgl;
  final _nominal = TextEditingController();
  final _catatan = TextEditingController();
  bool _simpan = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    _type = e?.type ?? (widget.masukAwal ? 'income' : 'expense');
    _kat = e?.category ?? (_type == 'income' ? katMasuk.first.nama : katKeluar.first.nama);
    _dompet = e?.wallet ?? 'Tunai';
    _keDompet = (e?.toWallet.isNotEmpty == true)
        ? e!.toWallet
        : (_dompet == 'Tunai' ? 'SeaBank' : 'Tunai');
    _tgl = e?.date ?? DateTime.now();
    if (e != null) {
      _nominal.text = ribuan(e.amount);
      _catatan.text = e.note;
    }
  }

  void _gantiJenis(String type) {
    setState(() {
      _type = type;
      if (type == 'income') {
        if (!katMasuk.any((k) => k.nama == _kat)) _kat = katMasuk.first.nama;
      } else if (type == 'expense') {
        if (!katKeluar.any((k) => k.nama == _kat)) _kat = katKeluar.first.nama;
      } else {
        _kat = 'Transfer';
        if (_keDompet == _dompet) {
          _keDompet = _dompet == 'Tunai' ? 'SeaBank' : 'Tunai';
        }
      }
    });
  }

  Future<void> _pilihTanggal() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tgl,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (d == null || !mounted) return;
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_tgl),
    );
    setState(() {
      _tgl = DateTime(d.year, d.month, d.day, t?.hour ?? _tgl.hour,
          t?.minute ?? _tgl.minute);
    });
  }

  Future<void> _save() async {
    final n = angka(_nominal.text);
    if (n <= 0) {
      setState(() => _err = 'Isi nominal dulu.');
      return;
    }
    if (_type == 'transfer' && _dompet == _keDompet) {
      setState(() => _err = 'Dompet asal dan tujuan harus berbeda.');
      return;
    }
    setState(() {
      _simpan = true;
      _err = null;
    });
    final tx = Tx(
      id: widget.edit?.id ?? '',
      type: _type,
      amount: n,
      category: _type == 'transfer' ? 'Transfer' : _kat,
      wallet: _dompet,
      toWallet: _type == 'transfer' ? _keDompet : '',
      note: _catatan.text.trim(),
      date: _tgl,
      source: widget.edit?.source ?? 'manual',
    );
    try {
      if (widget.edit == null) {
        Repo.addTxCepat(tx);
        Native.checkBudget();
      } else {
        Repo.updateTx(widget.edit!, tx).then((_) => Native.checkBudget()).catchError((_) {});
      }
      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() {
        _simpan = false;
        _err = 'Gagal menyimpan: $e';
      });
    }
  }

  Future<void> _hapus() async {
    final ok = await konfirmasi(context, 'Hapus transaksi?',
        'Transaksi ${rp(widget.edit!.amount)} akan dihapus permanen dan saldo akan dikembalikan.');
    if (!ok) return;
    Repo.deleteTx(widget.edit!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final warna = _type == 'income'
        ? C.inc
        : _type == 'transfer'
            ? C.ink
            : C.out;
    final kats = _type == 'income' ? katMasuk : katKeluar;

    return StreamBuilder<Prefs>(
      stream: Repo.prefs(),
      initialData: widget.prefs,
      builder: (context, snap) {
        final p = snap.data ?? widget.prefs ?? const Prefs();
        final dompetList = {...p.dompetTampil, _dompet, if (_type == 'transfer') _keDompet}.toList();

        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                            color: C.line, borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(children: [
                      Text(widget.edit == null ? 'Catat transaksi' : 'Ubah transaksi',
                          style: tTitle),
                      const Spacer(),
                      if (widget.edit != null)
                        IconButton(
                          onPressed: _hapus,
                          icon: const Icon(Icons.delete_outline, color: C.out),
                        ),
                    ]),
                    const SizedBox(height: 14),
                    _Toggle3(
                      aktif: _type,
                      onChanged: _gantiJenis,
                    ),
                    const SizedBox(height: 18),
                    const Label('Nominal'),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('Rp', style: numStyle(22, color: C.muted, weight: FontWeight.w500)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _nominal,
                            autofocus: widget.edit == null,
                            keyboardType: TextInputType.number,
                            inputFormatters: [RibuanFormatter()],
                            style: numStyle(36, color: warna, weight: FontWeight.w800),
                            cursorColor: warna,
                            decoration: InputDecoration(
                              border: InputBorder.none,
                              hintText: '0',
                              hintStyle: numStyle(36, color: C.line, weight: FontWeight.w800),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(color: C.line, height: 8),
                    if (_type != 'transfer') ...[
                      const SizedBox(height: 14),
                      const Label('Kategori'),
                      const SizedBox(height: 8),
                      Wrap(spacing: 8, runSpacing: 8, children: [
                        for (final k in kats)
                          Pill(
                            text: k.nama,
                            icon: k.icon,
                            selected: _kat == k.nama,
                            activeColor: warna,
                            onTap: () => setState(() => _kat = k.nama),
                          ),
                      ]),
                    ],
                    const SizedBox(height: 18),
                    Row(children: [
                      Label(_type == 'transfer' ? 'Dari dompet' : 'Dompet / bank'),
                      const Spacer(),
                      GestureDetector(
                        onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const DompetPage())),
                        child: const Text('Atur bank',
                            style: TextStyle(
                                fontFamily: kFont,
                                fontSize: 12.5,
                                color: C.ink,
                                fontWeight: FontWeight.w600)),
                      ),
                    ]),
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
                      const SizedBox(height: 16),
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
                    const SizedBox(height: 18),
                    Field(
                      controller: _catatan,
                      label: 'Catatan',
                      hint: _type == 'transfer'
                          ? 'Opsional, misal: tarik tunai ATM'
                          : 'Opsional, misal: makan siang',
                    ),
                    const SizedBox(height: 14),
                    Panel(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      onTap: _pilihTanggal,
                      child: Row(children: [
                        const Icon(Icons.event_outlined, size: 20, color: C.inkSoft),
                        const SizedBox(width: 10),
                        Expanded(child: Text('${tglPanjang(_tgl)}, ${jam(_tgl)}', style: tBody)),
                        const Text('Ubah',
                            style: TextStyle(
                                fontFamily: kFont, color: C.inkSoft, fontWeight: FontWeight.w600)),
                      ]),
                    ),
                    if (_err != null) ...[
                      const SizedBox(height: 12),
                      Text(_err!, style: tBody.copyWith(color: C.out)),
                    ],
                    const SizedBox(height: 18),
                    InkButton(
                      text: widget.edit == null ? 'Simpan' : 'Simpan perubahan',
                      color: warna,
                      loading: _simpan,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Toggle3 extends StatelessWidget {
  final String aktif;
  final ValueChanged<String> onChanged;
  const _Toggle3({required this.aktif, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    Widget seg(String id, String label, Color c) {
      final on = aktif == id;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(id),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? c : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(label,
                style: TextStyle(
                  fontFamily: kFont,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                  color: on ? Colors.white : C.muted,
                )),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: C.paperDim,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        seg('expense', 'Keluar', C.out),
        seg('income', 'Masuk', C.inc),
        seg('transfer', 'Pindah saldo', C.ink),
      ]),
    );
  }
}
