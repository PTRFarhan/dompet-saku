package com.dompetsaku.app

import android.content.Context
import com.google.android.gms.tasks.Tasks
import com.google.firebase.Timestamp
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FirebaseFirestore
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.concurrent.TimeUnit

/**
 * Membandingkan pengeluaran hari ini dengan target harian,
 * lalu memunculkan notifikasi boros, waspada, irit, atau target pemasukan tercapai.
 * Harus dipanggil di thread latar.
 */
object BudgetChecker {

    fun check(c: Context, malam: Boolean) {
        try {
            jalankan(c, malam)
        } catch (e: Exception) {
            Store.log(c, "Cek anggaran gagal: ${e.message}")
        }
    }

    private fun jalankan(c: Context, malam: Boolean) {
        val uid = FirebaseAuth.getInstance().currentUser?.uid ?: return
        val user = FirebaseFirestore.getInstance().collection("users").document(uid)
        val u = Tasks.await(user.get(), 20, TimeUnit.SECONDS)

        val target = u.getLong("dailyExpenseTarget") ?: 0L
        val warnPct = u.getLong("warnPercent") ?: 80L
        val iritPct = u.getLong("iritPercent") ?: 40L
        val nBoros = u.getBoolean("notifyBoros") ?: true
        val nIrit = u.getBoolean("notifyIrit") ?: true
        val targetMasuk = u.getLong("monthlyIncomeTarget") ?: 0L

        val cal = Calendar.getInstance()
        cal.set(Calendar.HOUR_OF_DAY, 0); cal.set(Calendar.MINUTE, 0)
        cal.set(Calendar.SECOND, 0); cal.set(Calendar.MILLISECOND, 0)
        val awalHari = cal.time
        cal.set(Calendar.DAY_OF_MONTH, 1)
        val awalBulan = cal.time

        val snap = Tasks.await(
            user.collection("transactions")
                .whereGreaterThanOrEqualTo("date", Timestamp(awalBulan))
                .get(),
            20, TimeUnit.SECONDS
        )

        var keluarHariIni = 0L
        var masukBulanIni = 0L
        for (d in snap.documents) {
            val amt = d.getLong("amount") ?: d.getDouble("amount")?.toLong() ?: 0L
            val tgl = d.getTimestamp("date")?.toDate() ?: continue
            if (d.getString("type") == "income") {
                masukBulanIni += amt
            } else if (d.getString("type") == "expense" && d.getString("category") != "Tabungan" && !tgl.before(awalHari)) {
                keluarHariIni += amt
            }
        }

        val hari = SimpleDateFormat("yyyyMMdd", Locale.ROOT).format(awalHari)
        val bulan = hari.substring(0, 6)

        if (target > 0 && nBoros) {
            if (keluarHariIni > target) {
                if (Store.sekali(c, "boros_$hari")) {
                    Notifier.peringatan(
                        c, 101, "Pengeluaran lewat target",
                        "Hari ini keluar ${rp(keluarHariIni)}, lebih ${rp(keluarHariIni - target)} dari target ${rp(target)}. Coba tahan jajan sampai besok."
                    )
                }
            } else if (keluarHariIni * 100 >= target * warnPct) {
                if (Store.sekali(c, "waspada_$hari")) {
                    val persen = keluarHariIni * 100 / target
                    Notifier.peringatan(
                        c, 102, "Pengeluaran mulai mepet",
                        "Sudah $persen% dari target harian. Sisa jatah hari ini ${rp(target - keluarHariIni)}."
                    )
                }
            }
        }

        if (malam && target > 0 && nIrit && keluarHariIni * 100 < target * iritPct) {
            if (Store.sekali(c, "irit_$hari")) {
                Notifier.peringatan(
                    c, 103, "Hari ini terlalu irit",
                    "Pengeluaran hari ini cuma ${rp(keluarHariIni)} dari target ${rp(target)}. Pastikan kebutuhan pokok seperti makan tetap terpenuhi."
                )
            }
        }

        if (targetMasuk > 0 && masukBulanIni >= targetMasuk) {
            if (Store.sekali(c, "masuk_$bulan")) {
                Notifier.peringatan(
                    c, 104, "Target pemasukan tercapai",
                    "Pemasukan bulan ini ${rp(masukBulanIni)}, sudah melewati target ${rp(targetMasuk)}."
                )
            }
        }
    }

    fun rp(v: Long): String {
        val s = kotlin.math.abs(v).toString()
        val b = StringBuilder()
        for (i in s.indices) {
            if (i > 0 && (s.length - i) % 3 == 0) b.append('.')
            b.append(s[i])
        }
        return (if (v < 0) "-Rp" else "Rp") + b
    }
}
