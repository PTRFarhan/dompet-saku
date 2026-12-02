package com.dompetsaku.app

import android.Manifest
import android.annotation.SuppressLint
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import org.json.JSONObject

object Notifier {
    private const val CH_ALERT = "peringatan"
    private const val CH_REC = "pencatatan"

    private fun siapkan(c: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val nm = c.getSystemService(NotificationManager::class.java) ?: return
            nm.createNotificationChannel(
                NotificationChannel(CH_ALERT, "Peringatan anggaran", NotificationManager.IMPORTANCE_HIGH)
                    .apply { description = "Boros, irit, dan target tercapai" }
            )
            nm.createNotificationChannel(
                NotificationChannel(CH_REC, "Transaksi tercatat", NotificationManager.IMPORTANCE_LOW)
                    .apply { description = "Info saat transaksi dari notifikasi berhasil dicatat" }
            )
        }
    }

    fun boleh(c: Context): Boolean {
        if (Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(c, Manifest.permission.POST_NOTIFICATIONS)
            != PackageManager.PERMISSION_GRANTED
        ) return false
        return NotificationManagerCompat.from(c).areNotificationsEnabled()
    }

    fun peringatan(c: Context, id: Int, judul: String, isi: String) = tampil(c, id, judul, isi, CH_ALERT)

    fun tercatat(c: Context, o: JSONObject) {
        val masuk = o.getString("type") == "income"
        val judul = (if (masuk) "Masuk " else "Keluar ") + BudgetChecker.rp(o.getLong("amount"))
        val isi = "${o.getString("wallet")} · ${o.getString("category")}. Ketuk untuk melihat atau mengubah."
        tampil(c, (o.getString("id").hashCode() and 0xfffff) + 1000, judul, isi, CH_REC)
    }

    @SuppressLint("MissingPermission")
    private fun tampil(c: Context, id: Int, judul: String, isi: String, ch: String) {
        if (!boleh(c)) return
        siapkan(c)
        val launch = c.packageManager.getLaunchIntentForPackage(c.packageName)
            ?: Intent(c, MainActivity::class.java)
        val pi = PendingIntent.getActivity(
            c, 0, launch,
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val n = NotificationCompat.Builder(c, ch)
            .setSmallIcon(R.drawable.ic_stat_dompet)
            .setContentTitle(judul)
            .setContentText(isi)
            .setStyle(NotificationCompat.BigTextStyle().bigText(isi))
            .setAutoCancel(true)
            .setContentIntent(pi)
            .setPriority(if (ch == CH_ALERT) NotificationCompat.PRIORITY_HIGH else NotificationCompat.PRIORITY_LOW)
            .build()
        try {
            NotificationManagerCompat.from(c).notify(id, n)
        } catch (e: SecurityException) {
            // Izin dicabut pengguna.
        }
    }
}
