import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'models.dart';

/// Jembatan ke kode Android (pembaca notifikasi, notifikasi peringatan).
/// Di website semua fungsi ini diam saja.
class Native {
  static const MethodChannel _ch = MethodChannel('dompet/native');

  static bool get android =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<T?> _call<T>(String m, [dynamic args]) async {
    if (!android) return null;
    try {
      return await _ch.invokeMethod<T>(m, args);
    } catch (e) {
      debugPrint('Native.$m gagal: $e');
      return null;
    }
  }

  static Future<void> onLogin() async {
    await _call('requestPostNotifications');
    await _call('scheduleDaily');
    await _call('flushQueue');
  }

  static Future<bool> notifAccess() async =>
      (await _call<bool>('isNotificationAccessGranted')) ?? false;

  static Future<bool> postNotifAllowed() async =>
      (await _call<bool>('isPostNotificationAllowed')) ?? false;

  static Future<void> openNotifAccess() => _call('openNotificationAccess');
  static Future<void> openAppInfo() => _call('openAppInfo');
  static Future<void> requestPostNotif() => _call('requestPostNotifications');
  static Future<void> checkBudget() => _call('checkBudget');

  static Future<List<Map<String, dynamic>>> apps() async {
    final r = await _call<List<dynamic>>('getApps');
    if (r == null) return [];
    return r.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<void> setApp(String pkg, bool on) =>
      _call('setAppWatched', {'package': pkg, 'watched': on});

  static Future<void> setAppHidden(String pkg, bool hidden) =>
      _call('setAppHidden', {'package': pkg, 'hidden': hidden});

  static Future<void> syncRules(List<NotifRule> rules) => _call(
        'syncRules',
        {'rules': jsonEncode(rules.map((r) => {'id': r.id, ...r.toMap()}).toList())},
      );

  static Future<List<String>> log() async {
    final r = await _call<List<dynamic>>('getLog');
    return r?.map((e) => e.toString()).toList() ?? [];
  }

  static Future<Map<String, dynamic>?> deviceInfo() async {
    final r = await _call<Map<dynamic, dynamic>>('getDeviceInfo');
    return r == null ? null : Map<String, dynamic>.from(r);
  }

  static Future<Map<String, dynamic>?> testParse(String text,
      {String pkg = '', String wallet = ''}) async {
    final r = await _call<Map<dynamic, dynamic>>(
        'testParse', {'text': text, 'pkg': pkg, 'wallet': wallet});
    return r == null ? null : Map<String, dynamic>.from(r);
  }
}
