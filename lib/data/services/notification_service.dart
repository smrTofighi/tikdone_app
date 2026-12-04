import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  int _notificationId(String taskId) => taskId.hashCode & 0x7FFFFFFF;

  Future<void> init() async {
    // ۱. تنظیم منطقه زمانی (تهران)
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Asia/Tehran'));

    // ۲. تنظیم آیکون نوتیفیکیشن
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notificationsPlugin.initialize(settings: initSettings);

    // ۳. درخواست مجوز نمایش نوتیفیکیشن در اندروید ۱۳+
    final androidImpl =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.requestNotificationsPermission();
  }

  // ==========================================
  // زمان‌بندی نوتیفیکیشن برای یک تسک
  // ==========================================
  Future<void> scheduleTaskNotification({
    required String taskId,
    required String title,
    required String body,
    required DateTime scheduledTime,
  }) async {
    // اگر زمان یادآور گذشته باشد، نوتیفیکیشن ثبت نمی‌شود
    if (scheduledTime.isBefore(DateTime.now())) return;

    final int notificationId = _notificationId(taskId);
    final tz.TZDateTime tzScheduledDate =
        tz.TZDateTime.from(scheduledTime, tz.local);
    const NotificationDetails details = NotificationDetails(
      android: AndroidNotificationDetails(
        'tikdone_reminders',
        'یادآور تسک‌ها',
        channelDescription: 'اعلان‌های مربوط به سررسید تسک‌های تیک‌دان',
        importance: Importance.max,
        priority: Priority.high,
        playSound: true,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final androidImpl =
        _notificationsPlugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    final bool canUseExact =
        (await androidImpl?.canScheduleExactNotifications()) ?? false;

    final AndroidScheduleMode scheduleMode = canUseExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    try {
      await _notificationsPlugin.zonedSchedule(
        id: notificationId,
        title: title,
        body: body.isEmpty ? 'زمان انجام تسک فرا رسیده است!' : body,
        scheduledDate: tzScheduledDate,
        notificationDetails: details,
        androidScheduleMode: scheduleMode,
      );
    } catch (e) {
      // اگر به هر دلیل مجوز آلارم دقیق در لحظه رد شد، با حالت غیردقیق زمان‌بندی کن تا برنامه کرش نکند
      if (scheduleMode == AndroidScheduleMode.exactAllowWhileIdle) {
        try {
          await _notificationsPlugin.zonedSchedule(
            id: notificationId,
            title: title,
            body: body.isEmpty ? 'زمان انجام تسک فرا رسیده است!' : body,
            scheduledDate: tzScheduledDate,
            notificationDetails: details,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          );
        } catch (fallbackError) {
          debugPrint('Notification schedule failed: $fallbackError');
        }
      } else {
        debugPrint('Notification schedule failed: $e');
      }
    }
  }

  // ==========================================
  // لغو نوتیفیکیشن (وقتی تسک حذف یا تکمیل شد)
  // ==========================================
  Future<void> cancelTaskNotification(String taskId) async {
    try {
      await _notificationsPlugin.cancel(id: _notificationId(taskId));
    } catch (e) {
      debugPrint('Notification cancel failed: $e');
    }
  }

  Future<void> cancelAllNotifications() async {
    try {
      await _notificationsPlugin.cancelAll();
    } catch (e) {
      debugPrint('Notification cancelAll failed: $e');
    }
  }
}
