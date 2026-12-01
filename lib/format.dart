import 'package:flutter/services.dart';

const List<String> kBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

const List<String> kHari = [
  'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu',
];

String ribuan(num v) {
  final s = v.abs().round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return b.toString();
}

String rp(num v) => '${v < 0 ? '-' : ''}Rp${ribuan(v)}';

/// Versi pendek untuk ruang sempit: Rp1,2 jt, Rp850 rb.
String rpPendek(num v) {
  final a = v.abs();
  final neg = v < 0 ? '-' : '';
  if (a >= 1000000) {
    final x = (a / 1000000);
    final t = x >= 10 ? x.toStringAsFixed(0) : x.toStringAsFixed(1);
    return '${neg}Rp${t.replaceAll('.', ',').replaceAll(',0', '')} jt';
  }
  if (a >= 1000) return '${neg}Rp${(a / 1000).round()} rb';
  return rp(v);
}

String dua(int n) => n.toString().padLeft(2, '0');

String jam(DateTime d) => '${dua(d.hour)}.${dua(d.minute)}';

String tglPanjang(DateTime d) =>
    '${kHari[d.weekday - 1]}, ${d.day} ${kBulan[d.month - 1]} ${d.year}';

String tglSedang(DateTime d) => '${d.day} ${kBulan[d.month - 1]} ${d.year}';

String tglHari(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Hari ini';
  if (diff == 1) return 'Kemarin';
  return '${kHari[d.weekday - 1]}, ${d.day} ${kBulan[d.month - 1]}';
}

String bulanTahun(DateTime d) => '${kBulan[d.month - 1]} ${d.year}';

int angka(String s) => int.tryParse(s.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;

DateTime awalHari(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime awalBulan(DateTime d) => DateTime(d.year, d.month);
DateTime bulanDepan(DateTime d) => DateTime(d.year, d.month + 1);

/// Format ketikan nominal jadi 25.000 secara langsung.
class RibuanFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return const TextEditingValue(text: '');
    final trimmed = digits.length > 12 ? digits.substring(0, 12) : digits;
    final text = ribuan(int.parse(trimmed));
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}
