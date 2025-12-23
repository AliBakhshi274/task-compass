import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tz;
import 'package:permission_handler/permission_handler.dart';

class NotificationHelper {
  static final _notifications = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    tz.initializeTimeZones();

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const linuxSettings = LinuxInitializationSettings(defaultActionName: 'Open notification');

    const settings = InitializationSettings(
      android: androidSettings, 
      iOS: iosSettings, 
      linux: linuxSettings
    );

    await _notifications.initialize(settings);

    if (Platform.isAndroid) {
      await Permission.notification.request();
      
      if (await Permission.scheduleExactAlarm.isDenied) {
        await Permission.scheduleExactAlarm.request();
      }
    }
  }

  static Future<void> scheduleBuildingInspection({
    required int buildingId,
    required String buildingName,
    required DateTime inspectionDate,
  }) async {
    await cancelBuildingNotifications(buildingId);

    final tzDate = tz.TZDateTime.from(inspectionDate, tz.local);
    final now = tz.TZDateTime.now(tz.local);

    if (tzDate.isAfter(now)) {
      await _schedule(
        id: buildingId * 10,
        title: 'Inspection Time!',
        body: 'It is time to inspect "$buildingName".',
        time: tzDate,
      );
    }

    final threeHoursBefore = tzDate.subtract(const Duration(hours: 3));
    if (threeHoursBefore.isAfter(now)) {
      await _schedule(
        id: buildingId * 10 + 1,
        title: 'Upcoming Inspection',
        body: '3 hours left until inspection of "$buildingName".',
        time: threeHoursBefore,
      );
    } 
    
    final oneDayBefore = tzDate.subtract(const Duration(days: 1));
    if (oneDayBefore.isAfter(now)) {
       await _schedule(
        id: buildingId * 10 + 2,
        title: 'Inspection Tomorrow',
        body: 'Reminder: Inspection for "$buildingName" is tomorrow.',
        time: oneDayBefore,
      );
    }
  }

  static Future<void> _schedule({
    required int id,
    required String title,
    required String body,
    required tz.TZDateTime time,
  }) async {
    if (Platform.isLinux) return;

    await _notifications.zonedSchedule(
      id,
      title,
      body,
      time,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'inspection_channel_v5',
          'Inspection Alerts',
          channelDescription: 'Critical notifications for inspections',
          importance: Importance.max,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
        ),
        iOS: DarwinNotificationDetails(presentSound: true),
      ),
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  static Future<void> cancelBuildingNotifications(int buildingId) async {
    await _notifications.cancel(buildingId * 10);
    await _notifications.cancel(buildingId * 10 + 1);
    await _notifications.cancel(buildingId * 10 + 2);
  }

  static Future<void> testNotification() async {
    final now = tz.TZDateTime.now(tz.local);
    final scheduledDate = now.add(const Duration(seconds: 5));

    await _schedule(
      id: 99999, 
      title: 'Test Notification',
      body: 'This is a test message. Please check sound and popup.',
      time: scheduledDate,
    );
  }
}