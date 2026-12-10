import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../models.dart';
import '../theme.dart';

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color color;
  final Color border;
  final VoidCallback? onTap;

  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color = C.card,
    this.border = C.line,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: box,
      ),
    );
  }
}

class Label extends StatelessWidget {
  final String text;
  final Color color;
  const Label(this.text, {super.key, this.color = C.muted});

  @override
  Widget build(BuildContext context) =>
      Text(text.toUpperCase(), style: tLabel.copyWith(color: color));
}

/// Garis kemajuan tipis dengan penanda target.
class Meter extends StatelessWidget {
  final double value; // 0..n, 1 = tepat di target
  final Color color;
  final Color track;
  final double height;

  const Meter({
    super.key,
    required this.value,
    required this.color,
    this.track = C.paperDim,
    this.height = 8,
  });

  @override
  Widget build(BuildContext context) {
    final v = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        child: Stack(children: [
          Positioned.fill(child: ColoredBox(color: track)),
          FractionallySizedBox(
            widthFactor: v,
            heightFactor: 1,
            child: ColoredBox(color: color),
          ),
        ]),
      ),
    );
  }
}

class Field extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String? hint;
  final bool obscure;
  final TextInputType? keyboard;
  final Widget? suffix;
  final String? prefixText;
  final List<TextInputFormatter>? formatters;
  final TextStyle? style;
  final ValueChanged<String>? onSubmitted;
  final bool autofocus;

  const Field({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.obscure = false,
    this.keyboard,
    this.suffix,
    this.prefixText,
    this.formatters,
    this.style,
    this.onSubmitted,
    this.autofocus = false,
  });

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c, width: w),
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Label(label),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboard,
          autofocus: autofocus,
          inputFormatters: formatters,
          onSubmitted: onSubmitted,
          style: style ?? tBody.copyWith(fontSize: 16),
          cursorColor: C.ink,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: tBody.copyWith(color: C.muted, fontSize: 15),
            isDense: true,
            filled: true,
            fillColor: C.card,
            suffixIcon: suffix,
            prefixText: prefixText,
            prefixStyle: tBody.copyWith(color: C.muted, fontSize: 15),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            enabledBorder: b(C.line),
            border: b(C.line),
            focusedBorder: b(C.ink, 1.4),
          ),
        ),
      ],
    );
  }
}

class InkButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool loading;
  final Color color;
  final IconData? icon;

  const InkButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.loading = false,
    this.color = C.ink,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color,
          foregroundColor: Colors.white,
          disabledBackgroundColor: color.withValues(alpha: 0.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
              fontFamily: kFont, fontSize: 16, fontWeight: FontWeight.w600),
        ),
        onPressed: loading ? null : onPressed,
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white))
            : Row(mainAxisSize: MainAxisSize.min, children: [
                if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                Text(text),
              ]),
      ),
    );
  }
}

class LineButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final Widget? leading;
  final Color color;

  const LineButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.leading,
    this.color = C.ink,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: const BorderSide(color: C.line, width: 1.2),
          backgroundColor: C.card,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle: const TextStyle(
              fontFamily: kFont, fontSize: 15, fontWeight: FontWeight.w600),
        ),
        onPressed: onPressed,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (leading != null) ...[leading!, const SizedBox(width: 10)],
          Text(text),
        ]),
      ),
    );
  }
}

/// Pilihan berbentuk kapsul, dipakai untuk kategori dan dompet.
class Pill extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  final Color activeColor;

  const Pill({
    super.key,
    required this.text,
    required this.selected,
    required this.onTap,
    this.icon,
    this.activeColor = C.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? activeColor : C.card,
      shape: StadiumBorder(
          side: BorderSide(color: selected ? activeColor : C.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: selected ? Colors.white : C.inkSoft),
              const SizedBox(width: 6),
            ],
            Text(text,
                style: TextStyle(
                  fontFamily: kFont,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                  color: selected ? Colors.white : C.ink,
                )),
          ]),
        ),
      ),
    );
  }
}

/// Saklar dua pilihan, misalnya Keluar atau Masuk.
class Toggle2 extends StatelessWidget {
  final String a;
  final String b;
  final bool isA;
  final ValueChanged<bool> onChanged;
  final Color colorA;
  final Color colorB;

  const Toggle2({
    super.key,
    required this.a,
    required this.b,
    required this.isA,
    required this.onChanged,
    this.colorA = C.ink,
    this.colorB = C.ink,
  });

  @override
  Widget build(BuildContext context) {
    Widget seg(String t, bool active, Color c, VoidCallback tap) => Expanded(
          child: GestureDetector(
            onTap: tap,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: active ? c : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(t,
                  style: TextStyle(
                    fontFamily: kFont,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: active ? Colors.white : C.muted,
                  )),
            ),
          ),
        );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: C.paperDim,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [
        seg(a, isA, colorA, () => onChanged(true)),
        seg(b, !isA, colorB, () => onChanged(false)),
      ]),
    );
  }
}

class TxTile extends StatelessWidget {
  final Tx tx;
  final VoidCallback? onTap;
  const TxTile({super.key, required this.tx, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = tx.transfer
        ? C.ink
        : tx.masuk
            ? C.inc
            : C.out;
    final labelSumber = switch (tx.source) {
      'notif' => 'otomatis',
      'ai' => 'asisten',
      'struk' => 'struk',
      _ => '',
    };
    final dompetTeks = tx.transfer && tx.toWallet.isNotEmpty
        ? '${tx.wallet} → ${tx.toWallet}'
        : tx.wallet;
    final sub = [
      dompetTeks,
      jam(tx.date),
      if (labelSumber.isNotEmpty) labelSumber,
    ].join(' · ');
    final prefix = tx.transfer
        ? ''
        : tx.masuk
            ? '+'
            : '−';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: c.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              tx.transfer ? Icons.swap_horiz : ikonKategori(tx.category, tx.masuk),
              size: 19,
              color: c,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tx.note.isNotEmpty
                      ? tx.note
                      : (tx.transfer ? 'Transfer' : tx.category),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tBody.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  tx.note.isNotEmpty
                      ? '${tx.transfer ? 'Transfer' : tx.category} · $sub'
                      : sub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tBody.copyWith(fontSize: 12.5, color: C.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('$prefix${rp(tx.amount)}',
              style: numStyle(15, color: c, weight: FontWeight.w600)),
        ]),
      ),
    );
  }
}

class EmptyNote extends StatelessWidget {
  final String text;
  final IconData icon;
  const EmptyNote(this.text, {super.key, this.icon = Icons.inbox_outlined});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(children: [
          Icon(icon, color: C.muted, size: 28),
          const SizedBox(height: 8),
          Text(text,
              textAlign: TextAlign.center,
              style: tBody.copyWith(color: C.muted)),
        ]),
      );
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: kFont)),
      behavior: SnackBarBehavior.floating,
      backgroundColor: C.ink,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
}

/// Dialog isian nominal sederhana.
Future<int?> mintaNominal(BuildContext context,
    {required String judul, int awal = 0, String? catatan}) {
  final c = TextEditingController(text: awal > 0 ? ribuan(awal) : '');
  return showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(judul, style: tTitle.copyWith(fontSize: 18)),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Field(
          controller: c,
          label: 'Nominal',
          hint: '0',
          autofocus: true,
          keyboard: TextInputType.number,
          formatters: [RibuanFormatter()],
          prefixText: 'Rp ',
          style: numStyle(18),
        ),
        if (catatan != null) ...[
          const SizedBox(height: 10),
          Text(catatan, style: tBody.copyWith(fontSize: 12.5, color: C.muted)),
        ],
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
    ),
  );
}

Future<bool> konfirmasi(BuildContext context, String judul, String isi,
    {String ya = 'Hapus'}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: C.paper,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(judul, style: tTitle.copyWith(fontSize: 18)),
      content: Text(isi, style: tBody),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: C.muted))),
        TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ya,
                style: const TextStyle(
                    color: C.out, fontWeight: FontWeight.w700))),
      ],
    ),
  );
  return r ?? false;
}
