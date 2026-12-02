package com.dompetsaku.app

import android.app.Notification
import android.content.Context
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import java.util.Calendar
import java.util.concurrent.TimeUnit

/** Menerima semua notifikasi yang masuk ke HP (setelah pengguna memberi akses). */
class TxListenerService : NotificationListenerService() {

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return
        try {
            if (sbn.packageName == packageName) return
            val n = sbn.notification ?: return
            if ((n.flags and Notification.FLAG_GROUP_SUMMARY) != 0) return
            val ex = n.extras ?: return
            val title = ex.getCharSequence(Notification.EXTRA_TITLE)?.toString() ?: ""
            val text = ex.getCharSequence(Notification.EXTRA_TEXT)?.toString() ?: ""
            val big = ex.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString() ?: ""
            val body = if (big.length > text.length) big else text
            val full = "$title $body".trim()
            if (full.isEmpty()) return
            TxEngine.handle(applicationContext, sbn.packageName, full, sbn.postTime)
        } catch (e: Exception) {
            Store.log(applicationContext, "Galat baca notifikasi: ${e.message}")
        }
    }
}

/** Dijalankan sekali sehari sekitar pukul 20.00 untuk cek "terlalu irit". */
class DailyWorker(ctx: Context, params: WorkerParameters) : Worker(ctx, params) {
    override fun doWork(): Result {
        TxEngine.flush(applicationContext)
        BudgetChecker.check(applicationContext, true)
        return Result.success()
    }

    companion object {
        fun schedule(c: Context) {
            val now = Calendar.getInstance()
            val next = Calendar.getInstance().apply {
                set(Calendar.HOUR_OF_DAY, 20)
                set(Calendar.MINUTE, 0)
                set(Calendar.SECOND, 0)
                if (before(now)) add(Calendar.DAY_OF_MONTH, 1)
            }
            val delay = next.timeInMillis - now.timeInMillis
            val req = PeriodicWorkRequestBuilder<DailyWorker>(1, TimeUnit.DAYS)
                .setInitialDelay(delay, TimeUnit.MILLISECONDS)
                .build()
            WorkManager.getInstance(c)
                .enqueueUniquePeriodicWork("cek_irit_malam", ExistingPeriodicWorkPolicy.KEEP, req)
        }
    }
}
