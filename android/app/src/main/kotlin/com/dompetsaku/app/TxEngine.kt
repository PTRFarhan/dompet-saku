package com.dompetsaku.app

import android.content.Context
import com.google.android.gms.tasks.Tasks
import com.google.firebase.Timestamp
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore
import org.json.JSONArray
import org.json.JSONObject
import java.security.MessageDigest
import java.util.Date
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/** Memproses notifikasi, menyimpan transaksi ke Firestore, dan memicu cek anggaran. */
object TxEngine {
    val exec: ExecutorService = Executors.newSingleThreadExecutor()

    fun handle(c: Context, pkg: String, text: String, time: Long) {
        exec.execute {
            try {
                proses(c, pkg, text, time)
            } catch (e: Exception) {
                Store.log(c, "Galat: ${e.message}")
            }
        }
    }

    private fun proses(c: Context, pkg: String, text: String, time: Long) {
        val p = TxParser.parse(text)
        if (!AppRegistry.isWatched(c, pkg)) {
            // Aplikasi tak dikenal yang notifikasinya mirip transaksi dicatat sebagai saran.
            if (p != null && !AppRegistry.known.containsKey(pkg)) AppRegistry.addDetected(c, pkg)
            return
        }
        val wallet = AppRegistry.walletName(c, pkg)
        if (p == null) {
            Store.log(c, "$wallet: dilewati (bukan transaksi)")
            return
        }
        val key = "$pkg|${p.type}|${p.amount}|${text.hashCode()}"
        if (Store.duplikat(c, key)) return

        val o = JSONObject()
            .put("id", sha("$pkg|$time|$text").take(24))
            .put("type", p.type)
            .put("amount", p.amount)
            .put("category", p.category)
            .put("wallet", wallet)
            .put("note", ringkas(text))
            .put("time", time)
            .put("app", pkg)
            .put("raw", text.take(300))
        simpan(c, o)
    }

    private fun ringkas(t: String): String {
        val s = t.replace('\n', ' ').trim()
        return if (s.length > 90) s.take(87) + "..." else s
    }

    private fun sha(s: String): String {
        val d = MessageDigest.getInstance("SHA-1").digest(s.toByteArray())
        return d.joinToString("") { "%02x".format(it) }
    }

    /** Dipanggil di thread latar. */
    fun simpan(c: Context, o: JSONObject, cekAnggaran: Boolean = true) {
        val uid = FirebaseAuth.getInstance().currentUser?.uid
        if (uid == null) {
            antre(c, o)
            Store.log(c, "Belum login, transaksi disimpan sementara")
            return
        }
        val data = hashMapOf<String, Any>(
            "type" to o.getString("type"),
            "amount" to o.getLong("amount"),
            "category" to o.getString("category"),
            "wallet" to o.getString("wallet"),
            "note" to o.getString("note"),
            "date" to Timestamp(Date(o.getLong("time"))),
            "source" to "notif",
            "app" to o.optString("app"),
            "raw" to o.optString("raw"),
            "createdAt" to FieldValue.serverTimestamp()
        )
        val ref = FirebaseFirestore.getInstance()
            .collection("users").document(uid)
            .collection("transactions").document(o.getString("id"))
        try {
            Tasks.await(ref.set(data), 20, TimeUnit.SECONDS)
        } catch (e: Exception) {
            // Saat offline, Firestore tetap menyimpan dan mengirimnya ketika online.
        }
        val jenis = if (o.getString("type") == "income") "Masuk" else "Keluar"
        Store.log(c, "$jenis Rp${o.getLong("amount")} dari ${o.getString("wallet")} (${o.getString("category")})")
        Notifier.tercatat(c, o)
        if (cekAnggaran) BudgetChecker.check(c, false)
    }

    @Synchronized
    private fun antre(c: Context, o: JSONObject) {
        val s = Store.sp(c)
        val arr = try { JSONArray(s.getString("queue", "[]")) } catch (e: Exception) { JSONArray() }
        arr.put(o)
        s.edit().putString("queue", arr.toString()).apply()
    }

    /** Kirim transaksi yang tertunda karena belum login. Dipanggil di thread latar. */
    fun flush(c: Context) {
        if (FirebaseAuth.getInstance().currentUser == null) return
        val s = Store.sp(c)
        val arr = synchronized(this) {
            val a = try { JSONArray(s.getString("queue", "[]")) } catch (e: Exception) { JSONArray() }
            s.edit().putString("queue", "[]").apply()
            a
        }
        if (arr.length() == 0) return
        for (i in 0 until arr.length()) simpan(c, arr.getJSONObject(i), cekAnggaran = false)
        BudgetChecker.check(c, false)
    }
}
