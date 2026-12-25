import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../i18n/app_translations.dart';
import '../src/rust/api.dart' as rust_api;

class AlarmService {
  static const MethodChannel _channel = MethodChannel('com.studyhub.studyhub_flutter/alarms');
  static const int pomodoroAlarmId = 9001;
  static int _lastScheduledCount = 0;

  static Future<void> schedulePomodoroAlarm({
    required int? endsAtEpochMs,
    required String phase,
    required String lang,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      if (endsAtEpochMs == null) {
        await _channel.invokeMethod('cancelAlarm', {'id': pomodoroAlarmId});
        return;
      }
      final title = phase == 'focus'
          ? tr(lang, 'pomoFocusDoneTitle')
          : tr(lang, 'pomoBreakDoneTitle');
      final body = phase == 'focus'
          ? tr(lang, 'pomoFocusDoneSub')
          : tr(lang, 'pomoBreakDoneSub');
      await _channel.invokeMethod('scheduleExactAlarm', {
        'id': pomodoroAlarmId,
        'triggerAtMs': endsAtEpochMs,
        'title': title,
        'body': body,
      });
    } catch (_) {
      // ignore on unsupported platforms or unit tests
    }
  }

  static Future<void> syncUpcomingBellAlarms(String lang) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      for (int id = 1000; id < 1000 + _lastScheduledCount; id++) {
        await _channel.invokeMethod('cancelAlarm', {'id': id});
      }
      final alarms = await rust_api.getUpcomingBellAlarms(daysAhead: 2);
      for (final a in alarms) {
        final title = a.kind == 'bell_end'
            ? '${tr(lang, 'bellSoonEnd')} (${a.timeLabel})'
            : '${tr(lang, 'bellSoonStart')} (${a.timeLabel})';
        final body = '${a.subject} · ${tr(lang, 'bellMinutesLeft', {'n': a.minutesLeft})}';
        await _channel.invokeMethod('scheduleExactAlarm', {
          'id': a.id,
          'triggerAtMs': a.triggerAtEpochMs,
          'title': title,
          'body': body,
        });
      }
      _lastScheduledCount = alarms.length;
    } catch (_) {
      // ignore in unit tests
    }
  }

  static Future<bool> requestNotificationPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    try {
      final res = await _channel.invokeMethod<bool>('requestNotificationPermission');
      return res ?? true;
    } catch (_) {
      return false;
    }
  }
}
