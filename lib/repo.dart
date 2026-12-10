import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models.dart';

/// Semua data disimpan di users/{uid}, sesuai Firestore Rules.
///
/// Saldo per dompet disimpan di users/{uid}.saldo dan ikut berubah (increment)
/// dalam batch yang sama setiap kali transaksi ditambah, diubah, atau dihapus.
class Repo {
  static FirebaseFirestore get _db => FirebaseFirestore.instance;
  static String get uid => FirebaseAuth.instance.currentUser!.uid;

  static DocumentReference<Map<String, dynamic>> get userDoc =>
      _db.collection('users').doc(uid);
  static CollectionReference<Map<String, dynamic>> get txCol =>
      userDoc.collection('transactions');
  static CollectionReference<Map<String, dynamic>> get goalCol =>
      userDoc.collection('goals');
  static CollectionReference<Map<String, dynamic>> get usulanCol =>
      userDoc.collection('proposals');
  static CollectionReference<Map<String, dynamic>> get aturanCol =>
      userDoc.collection('notifRules');
  static CollectionReference<Map<String, dynamic>> get notifLogCol =>
      userDoc.collection('notifLog');

  /// Anggaran bulanan satu kategori. Nilai 0 menghapus anggarannya.
  static Future<void> setAnggaranKategori(String kategori, int nilai) =>
      userDoc.set({
        'categoryBudgets': {
          kategori: nilai > 0 ? nilai : FieldValue.delete(),
        }
      }, SetOptions(merge: true));

  /// Transaksi dalam rentang [dari, sampai), sekali baca (untuk agen AI).
  static Future<List<Tx>> txAntara(DateTime dari, DateTime sampai) async {
    final s = await txCol
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(dari))
        .where('date', isLessThan: Timestamp.fromDate(sampai))
        .orderBy('date', descending: true)
        .get();
    return s.docs.map(Tx.fromDoc).toList();
  }

  static Future<Prefs> prefsSekali() async =>
      Prefs.fromMap((await userDoc.get()).data() ?? const <String, dynamic>{});

  static Future<List<Goal>> goalsSekali() async =>
      (await goalCol.get()).docs.map(Goal.fromDoc).toList();

  static Future<void> ensureUser(User u) async {
    final snap = await userDoc.get();
    if (snap.exists) return;
    await userDoc.set({
      'name': u.displayName ?? (u.email ?? '').split('@').first,
      'email': u.email ?? '',
      'dailyExpenseTarget': 0,
      'monthlyIncomeTarget': 0,
      'warnPercent': 80,
      'iritPercent': 40,
      'notifyBoros': true,
      'notifyIrit': true,
      'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  static Stream<Prefs> prefs() => userDoc
      .snapshots()
      .map((s) => Prefs.fromMap(s.data() ?? const <String, dynamic>{}));

  static Future<void> savePrefs(Map<String, dynamic> m) =>
      userDoc.set(m, SetOptions(merge: true));

  static Stream<List<Tx>> txRange(DateTime from, DateTime to) => txCol
      .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
      .where('date', isLessThan: Timestamp.fromDate(to))
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Tx.fromDoc).toList());

  // ---------------------------------------------------------------------------
  // Saldo
  // ---------------------------------------------------------------------------

  static void _efek(WriteBatch b, Map<String, int> efek, {int kali = 1}) {
    final m = <String, dynamic>{};
    efek.forEach((w, v) {
      if (w.isNotEmpty && v != 0) m[w] = FieldValue.increment(v * kali);
    });
    if (m.isEmpty) return;
    b.set(userDoc, {'saldo': m}, SetOptions(merge: true));
  }

  /// Menetapkan saldo sebenarnya sebuah dompet (misal setelah cek aplikasi bank).
  static Future<void> setSaldo(String dompet, int nilai) => userDoc.set({
        'saldo': {dompet: nilai}
      }, SetOptions(merge: true));

  /// Berhenti melacak saldo sebuah dompet.
  static Future<void> hapusSaldo(String dompet) => userDoc.set({
        'saldo': {dompet: FieldValue.delete()}
      }, SetOptions(merge: true));

  static Future<void> setDompetTampil(Set<String> tampil) =>
      savePrefs({'shownWallets': tampil.toList()..sort()});

  static Future<void> tambahDompetSendiri(String nama) => savePrefs({
        'customWallets': FieldValue.arrayUnion([nama])
      });

  static Future<void> hapusDompetSendiri(String nama) => savePrefs({
        'customWallets': FieldValue.arrayRemove([nama])
      });

  // ---------------------------------------------------------------------------
  // Transaksi
  // ---------------------------------------------------------------------------

  /// Menyimpan transaksi baru dan mengembalikan id dokumennya.
  static Future<String> addTx(Tx t) async {
    final ref = txCol.doc();
    final b = _db.batch();
    b.set(ref, {...t.toMap(), 'createdAt': FieldValue.serverTimestamp()});
    _efek(b, t.efekSaldo);
    await b.commit();
    return ref.id;
  }

  /// Versi tanpa menunggu server (untuk form, supaya tetap cepat saat sinyal jelek).
  static String addTxCepat(Tx t) {
    final ref = txCol.doc();
    final b = _db.batch();
    b.set(ref, {...t.toMap(), 'createdAt': FieldValue.serverTimestamp()});
    _efek(b, t.efekSaldo);
    b.commit();
    return ref.id;
  }

  static Future<void> updateTx(Tx lama, Tx baru) {
    final b = _db.batch();
    b.update(txCol.doc(baru.id), baru.toMap());
    _efek(b, lama.efekSaldo, kali: -1);
    _efek(b, baru.efekSaldo);
    return b.commit();
  }

  static Future<void> deleteTx(Tx t) {
    final b = _db.batch();
    b.delete(txCol.doc(t.id));
    _efek(b, t.efekSaldo, kali: -1);
    return b.commit();
  }

  static Future<Tx?> txById(String id) async {
    final s = await txCol.doc(id).get();
    return s.exists ? Tx.fromDoc(s) : null;
  }

  // ---------------------------------------------------------------------------
  // Aturan dan log notifikasi
  // ---------------------------------------------------------------------------

  static Stream<List<NotifRule>> aturan() => aturanCol
      .orderBy('createdAt', descending: true)
      .snapshots()
      .map((s) => s.docs.map(NotifRule.fromDoc).toList());

  static Future<List<NotifRule>> aturanSekali() async =>
      (await aturanCol.get()).docs.map(NotifRule.fromDoc).toList();

  static Future<String> simpanAturan(NotifRule r) async {
    if (r.id.isNotEmpty) {
      await aturanCol.doc(r.id).set(r.toMap(), SetOptions(merge: true));
      return r.id;
    }
    final ref = await aturanCol.add({...r.toMap(), 'createdAt': FieldValue.serverTimestamp()});
    return ref.id;
  }

  static Future<void> hapusAturan(String id) => aturanCol.doc(id).delete();

  static Stream<List<NotifLog>> notifLog({int batas = 60}) => notifLogCol
      .orderBy('time', descending: true)
      .limit(batas)
      .snapshots()
      .map((s) => s.docs.map(NotifLog.fromDoc).toList());

  static Future<List<NotifLog>> notifLogSekali({int batas = 30}) async =>
      (await notifLogCol.orderBy('time', descending: true).limit(batas).get())
          .docs
          .map(NotifLog.fromDoc)
          .toList();

  /// Menghapus log notifikasi lebih dari 14 hari supaya database tidak membengkak.
  static Future<void> bersihkanNotifLog() async {
    final batas = DateTime.now().subtract(const Duration(days: 14));
    final s = await notifLogCol
        .where('time', isLessThan: Timestamp.fromDate(batas))
        .limit(200)
        .get();
    if (s.docs.isEmpty) return;
    final b = _db.batch();
    for (final d in s.docs) {
      b.delete(d.reference);
    }
    await b.commit();
  }

  // ---------------------------------------------------------------------------
  // Tabungan
  // ---------------------------------------------------------------------------

  static Stream<List<Goal>> goals() => goalCol
      .orderBy('createdAt')
      .snapshots()
      .map((s) => s.docs.map(Goal.fromDoc).toList());

  static Future<void> addGoal(String name, int target, DateTime? deadline) =>
      goalCol.add({
        'name': name,
        'target': target,
        'saved': 0,
        'deadline': deadline == null ? null : Timestamp.fromDate(deadline),
        'createdAt': FieldValue.serverTimestamp(),
      });

  static Future<void> deleteGoal(String id) => goalCol.doc(id).delete();

  /// Setor (amount positif) atau ambil (amount negatif) dari tabungan.
  /// Jika catatTransaksi aktif, setoran tercatat sebagai pengeluaran
  /// kategori Tabungan dan pengambilan sebagai pemasukan.
  static Future<void> setorGoal(Goal g, int amount,
      {required bool catatTransaksi, String wallet = 'Tunai'}) async {
    final batch = _db.batch();
    batch.update(goalCol.doc(g.id), {'saved': FieldValue.increment(amount)});
    if (catatTransaksi && amount != 0) {
      final ref = txCol.doc();
      final t = Tx(
        type: amount > 0 ? 'expense' : 'income',
        amount: amount.abs(),
        category: amount > 0 ? kTabungan : 'Lainnya',
        wallet: wallet,
        note: amount > 0 ? 'Setor ke ${g.name}' : 'Ambil dari ${g.name}',
        date: DateTime.now(),
      );
      batch.set(ref, {...t.toMap(), 'createdAt': FieldValue.serverTimestamp()});
      _efek(batch, t.efekSaldo);
    }
    await batch.commit();
  }
}
