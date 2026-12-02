import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'models.dart';

/// Semua data disimpan di users/{uid}, sesuai Firestore Rules.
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

  static Future<void> addTx(Tx t) =>
      txCol.add({...t.toMap(), 'createdAt': FieldValue.serverTimestamp()});

  static Future<void> updateTx(Tx t) => txCol.doc(t.id).update(t.toMap());

  static Future<void> deleteTx(String id) => txCol.doc(id).delete();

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
      batch.set(ref, {
        ...Tx(
          type: amount > 0 ? 'expense' : 'income',
          amount: amount.abs(),
          category: amount > 0 ? kTabungan : 'Lainnya',
          wallet: wallet,
          note: amount > 0 ? 'Setor ke ${g.name}' : 'Ambil dari ${g.name}',
          date: DateTime.now(),
        ).toMap(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }
}
