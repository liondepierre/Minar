import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class PinnedNotificationService {
  static const _channel = MethodChannel('com.minar.app/pinned_notification');
  final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> _ensurePermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) {
      throw PlatformException(
          code: 'unavailable',
          message: 'Android notifications are unavailable');
    }
    if (await android.areNotificationsEnabled() != true) {
      await android.requestNotificationsPermission();
    }
    if (await android.areNotificationsEnabled() != true) {
      throw PlatformException(
          code: 'permission_denied',
          message: 'Enable notifications in Android settings');
    }
  }

  Future<void> enableAndUpdate({
    required String prayerName,
    required String prayerTime,
    required int triggerEpochMillis,
    required String subtitle,
    required String location,
  }) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime.fromMillisecondsSinceEpoch(triggerEpochMillis);
    final targetDay = DateTime(target.year, target.month, target.day);
    await enablePayload({
      'location': location,
      'subtitle': subtitle,
      'style': 'next',
      'labelFormat': 'turkish',
      'days': [
        if (targetDay != today)
          {'date': today.millisecondsSinceEpoch, 'prayers': <Object>[]},
        {
          'date': targetDay.millisecondsSinceEpoch,
          'prayers': [
            {
              'timestamp': triggerEpochMillis,
              'tr': prayerName,
              'en': prayerName,
              'ar': prayerName,
              'time': prayerTime,
              'alertId': -1,
            }
          ],
        }
      ],
    });
  }

  Future<void> enablePayload(Map<String, Object> payload) async {
    if (!Platform.isAndroid) return;
    await _ensurePermission();
    await _channel.invokeMethod<void>('enableAndUpdate', payload);
  }

  Future<void> updatePayload(Map<String, Object> payload) async {
    if (!Platform.isAndroid) return;
    await _channel.invokeMethod<void>('update', payload);
  }

  Future<void> disable() async {
    if (Platform.isAndroid) await _channel.invokeMethod<void>('disable');
  }

  Future<bool> isEnabled() async =>
      Platform.isAndroid &&
      (await _channel.invokeMethod<bool>('isEnabled') ?? false);
}
