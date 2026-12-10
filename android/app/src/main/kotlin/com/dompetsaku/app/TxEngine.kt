package com.dompetsaku.app

import android.content.Context
import com.google.android.gms.tasks.Tasks
import com.google.firebase.Timestamp
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.SetOptions
import org.json.JSONArray
import org.json.JSONObject
import java.security.MessageDigest
import java.util.Date
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/** Memproses notifikasi, menyimpan transaksi & saldo ke Firestore, dan merekam log untuk pelatihan. */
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
        val wallet = AppRegistry.walletName(c, pkg)
        val res = TxParser.parseWithRules(c, text, pkg, wallet)

        if (!AppRegistry.isWatched(c, pkg)) {
            if (!AppRegistry.isHidden(c, pkg) && !AppRegistry.known.containsKey(pkg)) {
                if (res is TxParser.Result.Matched || AppRegistry.isLikelyFinancial(c, pkg)) {
                    AppRegistry.addDetected(c, pkg)
                }
            }
            return
        }

        when (res) {
            is TxParser.Result.IgnoredByRule -> {
                Store.log(c, "$wallet: diabaikan (aturan \"${res.keyword}\")")
                simpanLogNotif(pkg, wallet, text, time, "Diabaikan (aturan: ${res.keyword})")
                return
            }
            is TxParser.Result.NotMatched -> {
                Store.log(c, "$wallet: dilewati (bukan transaksi)")
                simpanLogNotif(pkg, wallet, text, time, "Dilewati (bukan transaksi)")
                return
            }
            is TxParser.Result.Matched -> {
                val p = res.parsed
                val key = "$pkg|${p.type}|${p.amount}|${text.hashCode()}"
                if (Store.duplikat(c, key)) return

                val dompetAkhir = if (p.walletOverride.isNotEmpty()) p.walletOverride else wallet
                val catatanAkhir = if (p.noteOverride.isNotEmpty()) p.noteOverride else ringkas(text)
                val o = JSONObject()
                    .put("id", sha("$pkg|$time|$text").take(24))
                    .put("type", p.type)
                    .put("amount", p.amount)
                    .put("category", p.category)
                    .put("wallet", dompetAkhir)
                    .put("note", catatanAkhir)
                    .put("time", time)
                    .put("app", pkg)
                    .put("raw", text.take(300))
                val jenis = if (p.type == "income") "Masuk" else "Keluar"
                val infoRule = if (p.ruleMatched.isNotEmpty()) " [aturan: ${p.ruleMatched}]" else ""
                simpanLogNotif(pkg, dompetAkhir, text, time, "$jenis Rp${p.amount} (${p.category})$infoRule")
                simpan(c, o)
            }
        }
    }

    private fun simpanLogNotif(pkg: String, wallet: String, text: String, time: Long, hasil: String) {
        val uid = FirebaseAuth.getInstance().currentUser?.uid ?: return
        try {
            val id = sha("log|$pkg|$time|$text").take(20)
            val data = hashMapOf<String, Any>(
                "app" to pkg,
                "wallet" to wallet,
                "text" to text.take(300),
                "time" to Timestamp(Date(time)),
                "hasil" to hasil
            )
            FirebaseFirestore.getInstance()
                .collection("users").document(uid)
                .collection("notifLog").document(id)
                .set(data)
        } catch (_: Exception) {
        }
    }

    private fun ringkas(t: String): String {
        val s = t.replace('\n', ' ').trim()
        return if (s.length > 90) s.take(87) + "..." else s
    }

    private fun sha(s: String): String {
        val d = MessageDigest.getInstance("SHA-1").digest(s.toByteArray())
        return d.joinToString("") { "%02x".format(it) }
    }

    /** Dipanggil di thread latar. Menyimpan transaksi sekaligus memperbarui saldo dompet. */
    fun simpan(c: Context, o: JSONObject, cekAnggaran: Boolean = true) {
        val uid = FirebaseAuth.getInstance().currentUser?.uid
        if (uid == null) {
            antre(c, o)
            Store.log(c, "Belum login, transaksi disimpan sementara")
            return
        }
        val type = o.getString("type")
        val amount = o.getLong("amount")
        val wallet = o.getString("wallet")
        val data = hashMapOf<String, Any>(
            "type" to type,
            "amount" to amount,
            "category" to o.getString("category"),
            "wallet" to wallet,
            "note" to o.getString("note"),
            "date" to Timestamp(Date(o.getLong("time"))),
            "source" to "notif",
            "app" to o.optString("app"),
            "raw" to o.optString("raw"),
            "createdAt" to FieldValue.serverTimestamp()
        )
        val db = FirebaseFirestore.getInstance()
        val userRef = db.collection("users").document(uid)
        val txRef = userRef.collection("transactions").document(o.getString("id"))
        val delta = if (type == "income") amount else -amount
        val batch = db.batch()
        batch.set(txRef, data)
        if (wallet.isNotEmpty() && delta != 0L) {
            batch.set(
                userRef,
                hashMapOf("saldo" to hashMapOf(wallet to FieldValue.increment(delta))),
                SetOptions.merge()
            )
        }
        try {
            Tasks.await(batch.commit(), 20, TimeUnit.SECONDS)
        } catch (_: Exception) {
        }
        val jenis = if (type == "income") "Masuk" else "Keluar"
        Store.log(c, "$jenis Rp$amount dari $wallet (${o.getString("category")})")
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
