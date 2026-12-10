import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'daftar_bank.dart';

export 'daftar_bank.dart';

const String kTabungan = 'Tabungan';

class Kat {
  final String nama;
  final IconData icon;
  const Kat(this.nama, this.icon);
}

const List<Kat> katKeluar = [
  Kat('Makan & Minum', Icons.ramen_dining_outlined),
  Kat('Transportasi', Icons.two_wheeler_outlined),
  Kat('Belanja', Icons.shopping_bag_outlined),
  Kat('Pulsa & Kuota', Icons.signal_cellular_alt),
  Kat('Tagihan', Icons.receipt_long_outlined),
  Kat('Hiburan', Icons.sports_esports_outlined),
  Kat('Kesehatan', Icons.healing_outlined),
  Kat('Pendidikan', Icons.menu_book_outlined),
  Kat(kTabungan, Icons.savings_outlined),
  Kat('Lainnya', Icons.more_horiz),
];

const List<Kat> katMasuk = [
  Kat('Uang Saku', Icons.wallet_outlined),
  Kat('Gaji', Icons.work_outline),
  Kat('Transfer Masuk', Icons.call_received),
  Kat('Bonus', Icons.card_giftcard_outlined),
  Kat('Cashback', Icons.replay_outlined),
  Kat('Lainnya', Icons.more_horiz),
];

/// Nama dompet bawaan (urutan tampil). Daftar lengkap bank ada di daftar_bank.dart.
List<String> get kDompet => kSemuaDompet.map((d) => d.nama).toList();

IconData ikonKategori(String nama, bool masuk) {
  final list = masuk ? katMasuk : katKeluar;
  for (final k in list) {
    if (k.nama == nama) return k.icon;
  }
  for (final k in [...katKeluar, ...katMasuk]) {
    if (k.nama == nama) return k.icon;
  }
  return masuk ? Icons.south_west : Icons.north_east;
}

int _int(dynamic v) => v is num ? v.round() : int.tryParse('$v') ?? 0;

class Tx {
  final String id;
  final String type; // 'income', 'expense', atau 'transfer'
  final int amount;
  final String category;
  final String wallet; // dompet asal (untuk transfer) atau dompet transaksi
  final String toWallet; // dompet tujuan, khusus transfer
  final String note;
  final DateTime date;
  final String source; // 'manual', 'notif', 'ai', atau 'struk'

  const Tx({
    this.id = '',
    required this.type,
    required this.amount,
    required this.category,
    required this.wallet,
    this.toWallet = '',
    this.note = '',
    required this.date,
    this.source = 'manual',
  });

  bool get masuk => type == 'income';
  bool get keluar => type == 'expense';
  bool get transfer => type == 'transfer';

  /// Perubahan saldo per dompet akibat transaksi ini.
  Map<String, int> get efekSaldo {
    if (transfer) {
      if (wallet == toWallet) return const {};
      return {wallet: -amount, toWallet: amount};
    }
    return {wallet: masuk ? amount : -amount};
  }

  Tx copyWith({String? id}) => Tx(
        id: id ?? this.id,
        type: type,
        amount: amount,
        category: category,
        wallet: wallet,
        toWallet: toWallet,
        note: note,
        date: date,
        source: source,
      );

  factory Tx.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    final ts = m['date'];
    return Tx(
      id: d.id,
      type: (m['type'] ?? 'expense').toString(),
      amount: _int(m['amount']),
      category: (m['category'] ?? 'Lainnya').toString(),
      wallet: (m['wallet'] ?? 'Lainnya').toString(),
      toWallet: (m['toWallet'] ?? '').toString(),
      note: (m['note'] ?? '').toString(),
      date: ts is Timestamp ? ts.toDate() : DateTime.now(),
      source: (m['source'] ?? 'manual').toString(),
    );
  }

  Map<String, dynamic> toMap() => {
        'type': type,
        'amount': amount,
        'category': category,
        'wallet': wallet,
        if (transfer) 'toWallet': toWallet,
        'note': note,
        'date': Timestamp.fromDate(date),
        'source': source,
      };
}

/// Aturan pembacaan notifikasi yang diajarkan pengguna (manual atau lewat asisten).
/// Semua kata kunci (dipisah koma) harus ada di teks notifikasi.
class NotifRule {
  final String id;
  final String kataKunci;
  final String aplikasi; // nama paket Android atau nama dompet, kosong = semua aplikasi
  final String aksi; // 'abaikan', 'masuk', 'keluar'
  final String kategori;
  final String dompet;
  final String catatan;
  final bool aktif;
  final String sumber; // 'manual' atau 'ai'
  final String contoh;

  const NotifRule({
    this.id = '',
    required this.kataKunci,
    this.aplikasi = '',
    required this.aksi,
    this.kategori = '',
    this.dompet = '',
    this.catatan = '',
    this.aktif = true,
    this.sumber = 'manual',
    this.contoh = '',
  });

  List<String> get kata => kataKunci
      .split(',')
      .map((e) => e.trim().toLowerCase())
      .where((e) => e.isNotEmpty)
      .toList();

  String get aksiLabel => switch (aksi) {
        'abaikan' => 'Abaikan',
        'masuk' => 'Catat sebagai pemasukan',
        'keluar' => 'Catat sebagai pengeluaran',
        _ => aksi,
      };

  /// Cocokkan dengan teks notifikasi (meniru logika di Kotlin).
  bool cocok(String teks, {String paket = '', String namaDompet = ''}) {
    if (!aktif || kata.isEmpty) return false;
    if (aplikasi.isNotEmpty) {
      final a = aplikasi.toLowerCase();
      if (a != paket.toLowerCase() && a != namaDompet.toLowerCase()) return false;
    }
    final low = teks.toLowerCase();
    return kata.every(low.contains);
  }

  factory NotifRule.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    return NotifRule.fromMap(m, id: d.id);
  }

  factory NotifRule.fromMap(Map<String, dynamic> m, {String id = ''}) => NotifRule(
        id: id,
        kataKunci: (m['kataKunci'] ?? '').toString(),
        aplikasi: (m['aplikasi'] ?? '').toString(),
        aksi: (m['aksi'] ?? 'abaikan').toString(),
        kategori: (m['kategori'] ?? '').toString(),
        dompet: (m['dompet'] ?? '').toString(),
        catatan: (m['catatan'] ?? '').toString(),
        aktif: m['aktif'] != false,
        sumber: (m['sumber'] ?? 'manual').toString(),
        contoh: (m['contoh'] ?? '').toString(),
      );

  Map<String, dynamic> toMap() => {
        'kataKunci': kataKunci,
        'aplikasi': aplikasi,
        'aksi': aksi,
        'kategori': kategori,
        'dompet': dompet,
        'catatan': catatan,
        'aktif': aktif,
        'sumber': sumber,
        'contoh': contoh,
      };
}

/// Notifikasi dari aplikasi keuangan yang dibaca HP (disimpan untuk dilatih).
class NotifLog {
  final String id;
  final String app;
  final String wallet;
  final String text;
  final DateTime time;
  final String hasil;

  const NotifLog({
    required this.id,
    required this.app,
    required this.wallet,
    required this.text,
    required this.time,
    required this.hasil,
  });

  factory NotifLog.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    final t = m['time'];
    return NotifLog(
      id: d.id,
      app: (m['app'] ?? '').toString(),
      wallet: (m['wallet'] ?? '').toString(),
      text: (m['text'] ?? '').toString(),
      time: t is Timestamp ? t.toDate() : DateTime.now(),
      hasil: (m['hasil'] ?? '').toString(),
    );
  }
}

class Goal {
  final String id;
  final String name;
  final int target;
  final int saved;
  final DateTime? deadline;

  const Goal({
    required this.id,
    required this.name,
    required this.target,
    required this.saved,
    this.deadline,
  });

  double get progress => target <= 0 ? 0 : (saved / target).clamp(0, 1).toDouble();
  bool get tercapai => target > 0 && saved >= target;

  factory Goal.fromDoc(DocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data() ?? const {};
    final dl = m['deadline'];
    return Goal(
      id: d.id,
      name: (m['name'] ?? 'Tabungan').toString(),
      target: _int(m['target']),
      saved: _int(m['saved']),
      deadline: dl is Timestamp ? dl.toDate() : null,
    );
  }
}

class Prefs {
  final String name;
  final int dailyExpenseTarget;
  final int monthlyIncomeTarget;
  final int warnPercent;
  final int iritPercent;
  final bool notifyBoros;
  final bool notifyIrit;
  final Map<String, int> categoryBudgets; // anggaran bulanan per kategori
  final Map<String, int> saldo; // saldo per dompet, berubah otomatis dari transaksi
  final Set<String> shownWallets; // dompet/bank yang ditampilkan, sisanya disembunyikan
  final List<String> customWallets; // dompet buatan pengguna

  const Prefs({
    this.name = '',
    this.dailyExpenseTarget = 0,
    this.monthlyIncomeTarget = 0,
    this.warnPercent = 80,
    this.iritPercent = 40,
    this.notifyBoros = true,
    this.notifyIrit = true,
    this.categoryBudgets = const {},
    this.saldo = const {},
    this.shownWallets = kDompetUtama,
    this.customWallets = const [],
  });

  bool tampil(String nama) => shownWallets.contains(nama) || customWallets.contains(nama);

  /// Nama dompet bawaan yang sedang disembunyikan.
  Set<String> get hiddenWallets =>
      {for (final d in kSemuaDompet) if (!shownWallets.contains(d.nama)) d.nama};

  /// Dompet yang tampil di pilihan (bawaan yang tidak disembunyikan + buatan sendiri).
  List<String> get dompetTampil => [
        for (final d in kSemuaDompet)
          if (shownWallets.contains(d.nama)) d.nama,
        for (final d in customWallets)
          if (!kSemuaDompet.any((x) => x.nama == d)) d,
      ];

  /// Dompet di panel saldo: yang tampil dan sudah punya saldo tercatat.
  List<String> get dompetSaldo => [
        for (final d in dompetTampil)
          if (saldo.containsKey(d)) d,
      ];

  int get totalSaldo =>
      dompetSaldo.fold<int>(0, (a, d) => a + (saldo[d] ?? 0));

  factory Prefs.fromMap(Map<String, dynamic> m) => Prefs(
        name: (m['name'] ?? '').toString(),
        dailyExpenseTarget: _int(m['dailyExpenseTarget']),
        monthlyIncomeTarget: _int(m['monthlyIncomeTarget']),
        warnPercent: m['warnPercent'] == null ? 80 : _int(m['warnPercent']),
        iritPercent: m['iritPercent'] == null ? 40 : _int(m['iritPercent']),
        notifyBoros: m['notifyBoros'] != false,
        notifyIrit: m['notifyIrit'] != false,
        categoryBudgets: _budgets(m['categoryBudgets']),
        saldo: _saldo(m['saldo']),
        shownWallets: m['shownWallets'] is List
            ? (m['shownWallets'] as List).map((e) => e.toString()).toSet()
            : kDompetUtama,
        customWallets: m['customWallets'] is List
            ? (m['customWallets'] as List).map((e) => e.toString()).toList()
            : const [],
      );

  static Map<String, int> _saldo(dynamic v) {
    if (v is! Map) return const {};
    final out = <String, int>{};
    v.forEach((k, val) => out[k.toString()] = _int(val));
    return out;
  }

  static Map<String, int> _budgets(dynamic v) {
    if (v is! Map) return const {};
    final out = <String, int>{};
    v.forEach((k, val) {
      final n = _int(val);
      if (n > 0) out[k.toString()] = n;
    });
    return out;
  }
}

/// Status pengeluaran hari ini terhadap target harian.
enum Level { kosong, aman, waspada, boros, irit }

class DayStatus {
  final int spent;
  final int target;
  final Level level;
  const DayStatus(this.spent, this.target, this.level);

  double get ratio => target <= 0 ? 0 : spent / target;

  String get judul {
    switch (level) {
      case Level.kosong:
        return 'Target harian belum diatur';
      case Level.aman:
        return 'Masih aman';
      case Level.waspada:
        return 'Mulai mepet';
      case Level.boros:
        return 'Lewat target';
      case Level.irit:
        return 'Terlalu irit';
    }
  }

  String get pesan {
    switch (level) {
      case Level.kosong:
        return 'Atur target pengeluaran harian di tab Target supaya peringatan boros dan irit bisa jalan.';
      case Level.aman:
        return 'Sisa jatah hari ini ${_rp(target - spent)}.';
      case Level.waspada:
        return 'Sudah ${(ratio * 100).round()}% dari target. Sisa ${_rp(target - spent)}.';
      case Level.boros:
        return 'Lebih ${_rp(spent - target)} dari target hari ini.';
      case Level.irit:
        return 'Baru ${(ratio * 100).round()}% dari target. Pastikan kebutuhan pokok seperti makan tetap terpenuhi.';
    }
  }

  static String _rp(int v) {
    final s = v.abs().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
      b.write(s[i]);
    }
    return 'Rp$b';
  }
}

/// Pengeluaran kategori Tabungan tidak dihitung sebagai jajan harian.
int belanjaHariIni(List<Tx> list, DateTime now) {
  final start = DateTime(now.year, now.month, now.day);
  final end = start.add(const Duration(days: 1));
  var total = 0;
  for (final t in list) {
    if (!t.keluar || t.category == kTabungan) continue;
    if (!t.date.isBefore(start) && t.date.isBefore(end)) total += t.amount;
  }
  return total;
}

DayStatus nilaiHari(List<Tx> list, Prefs p, DateTime now) {
  final spent = belanjaHariIni(list, now);
  final target = p.dailyExpenseTarget;
  if (target <= 0) return DayStatus(spent, target, Level.kosong);
  final r = spent / target;
  if (r > 1) return DayStatus(spent, target, Level.boros);
  if (r * 100 >= p.warnPercent) return DayStatus(spent, target, Level.waspada);
  // Irit baru dinilai menjelang malam, supaya pagi hari tidak dianggap irit.
  if (now.hour >= 19 && r * 100 < p.iritPercent) {
    return DayStatus(spent, target, Level.irit);
  }
  return DayStatus(spent, target, Level.aman);
}
