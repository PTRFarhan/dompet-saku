import 'package:flutter/material.dart';

import '../format.dart';
import '../models.dart';
import '../native.dart';
import '../repo.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// Lembar isian transaksi. Kirim [edit] untuk mengubah transaksi lama.
Future<void> bukaFormTx(BuildContext context, {Tx? edit, bool masuk = false}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: C.paper,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _TxForm(edit: edit, masukAwal: masuk),
  );
}

class _TxForm extends StatefulWidget {
  final Tx? edit;
  final bool masukAwal;
  const _TxForm({this.edit, this.masukAwal = false});

  @override
  State<_TxForm> createState() => _TxFormState();
}

class _TxFormState extends State<_TxForm> {
  late bool _masuk;
  late String _kat;
  late String _dompet;
  late DateTime _tgl;
  final _nominal = TextEditingController();
  final _catatan = TextEditingController();
  bool _simpan = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    final e = widget.edit;
    _masuk = e?.masuk ?? widget.masukAwal;
    _kat = e?.category ?? (_masuk ? katMasuk.first.nama : katKeluar.first.nama);
    _dompet = e?.wallet ?? 'Tunai';
    _tgl = e?.date ?? DateTime.now();
    if (e != null) {
      _nominal.text = ribuan(e.amount);
      _catatan.text = e.note;
    }
  }

  void _gantiJenis(bool masuk) {
    setState(() {
      _masuk = masuk;
      final list = masuk ? katMasuk : katKeluar;
      if (!list.any((k) => k.nama == _kat)) _kat = list.first.nama;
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
    setState(() {
      _simpan = true;
      _err = null;
    });
    final tx = Tx(
      id: widget.edit?.id ?? '',
      type: _masuk ? 'income' : 'expense',
      amount: n,
      category: _kat,
      wallet: _dompet,
      note: _catatan.text.trim(),
      date: _tgl,
      source: widget.edit?.source ?? 'manual',
    );
    try {
      // Tidak menunggu server supaya tetap cepat saat sinyal jelek.
      final f = widget.edit == null ? Repo.addTx(tx) : Repo.updateTx(tx);
      f.then((_) => Native.checkBudget()).catchError((_) {});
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
        'Transaksi ${rp(widget.edit!.amount)} akan dihapus permanen.');
    if (!ok) return;
    Repo.deleteTx(widget.edit!.id);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final warna = _masuk ? C.inc : C.out;
    final kats = _masuk ? katMasuk : katKeluar;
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
                Toggle2(
                  a: 'Keluar',
                  b: 'Masuk',
                  isA: !_masuk,
                  colorA: C.out,
                  colorB: C.inc,
                  onChanged: (keluar) => _gantiJenis(!keluar),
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
                const SizedBox(height: 18),
                const Label('Dari / ke'),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final d in {...kDompet, _dompet})
                    Pill(
                      text: d,
                      selected: _dompet == d,
                      onTap: () => setState(() => _dompet = d),
                    ),
                ]),
                const SizedBox(height: 18),
                Field(controller: _catatan, label: 'Catatan', hint: 'Opsional, misal: makan siang'),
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
  }
}
