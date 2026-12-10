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
                        "setAppHidden" -> {
                            val pkg = call.argument<String>("package") ?: ""
                            val hidden = call.argument<Boolean>("hidden") ?: false
                            if (pkg.isNotEmpty()) AppRegistry.setHidden(c, pkg, hidden)
                            result.success(null)
                        }
                        "syncRules" -> {
                            val rules = call.argument<String>("rules") ?: "[]"
                            Store.setRulesJson(c, rules)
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
                            val txt = call.argument<String>("text") ?: ""
                            val pkg = call.argument<String>("pkg") ?: ""
                            val wallet = call.argument<String>("wallet") ?: ""
                            when (val r = TxParser.parseWithRules(c, txt, pkg, wallet)) {
                                is TxParser.Result.Matched -> result.success(
                                    mapOf(
                                        "type" to r.parsed.type,
                                        "amount" to r.parsed.amount,
                                        "category" to r.parsed.category,
                                        "rule" to r.parsed.ruleMatched
                                    )
                                )
                                else -> result.success(null)
                            }
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("ERR", e.message, null)
                }
            }
    }
}
