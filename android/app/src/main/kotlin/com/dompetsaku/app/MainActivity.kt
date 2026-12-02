package com.dompetsaku.app

import android.Manifest
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "dompet/native")
            .setMethodCallHandler { call, result ->
                val c = applicationContext
                try {
                    when (call.method) {
                        "isNotificationAccessGranted" -> result.success(
                            NotificationManagerCompat.getEnabledListenerPackages(c).contains(packageName)
                        )
                        "isPostNotificationAllowed" -> result.success(Notifier.boleh(c))
                        "openNotificationAccess" -> {
                            startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                            result.success(null)
                        }
                        "openAppInfo" -> {
                            startActivity(
                                Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS)
                                    .setData(Uri.fromParts("package", packageName, null))
                            )
                            result.success(null)
                        }
                        "requestPostNotifications" -> {
                            if (Build.VERSION.SDK_INT >= 33) {
                                ActivityCompat.requestPermissions(
                                    this, arrayOf(Manifest.permission.POST_NOTIFICATIONS), 7
                                )
                            }
                            result.success(null)
                        }
                        "scheduleDaily" -> {
                            DailyWorker.schedule(c)
                            result.success(null)
                        }
                        "flushQueue" -> {
                            TxEngine.exec.execute { TxEngine.flush(c) }
                            result.success(null)
                        }
                        "checkBudget" -> {
                            TxEngine.exec.execute { BudgetChecker.check(c, false) }
                            result.success(null)
                        }
                        "getApps" -> result.success(AppRegistry.list(c))
                        "setAppWatched" -> {
                            val pkg = call.argument<String>("package") ?: ""
                            val on = call.argument<Boolean>("watched") ?: false
                            if (pkg.isNotEmpty()) AppRegistry.setWatched(c, pkg, on)
                            result.success(null)
                        }
                        "getLog" -> result.success(Store.logs(c))
                        "getDeviceInfo" -> result.success(
                            mapOf(
                                "manufacturer" to (Build.MANUFACTURER ?: ""),
                                "brand" to (Build.BRAND ?: ""),
                                "model" to (Build.MODEL ?: ""),
                                "release" to (Build.VERSION.RELEASE ?: ""),
                                "sdk" to Build.VERSION.SDK_INT
                            )
                        )
                        "testParse" -> {
                            val p = TxParser.parse(call.argument<String>("text") ?: "")
                            result.success(
                                if (p == null) null else mapOf(
                                    "type" to p.type,
                                    "amount" to p.amount,
                                    "category" to p.category
                                )
                            )
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("ERR", e.message, null)
                }
            }
    }
}
