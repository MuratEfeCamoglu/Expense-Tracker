import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// What the app needs from local notifications; tests run without one.
abstract class AppNotifier {
  Future<bool> requestPermission();
  Future<void> show(int id, String title, String body);
  Future<void> scheduleDailyReminder(TimeOfDay time);
  Future<void> cancelDailyReminder();
}

class NotificationService implements AppNotifier {
  static const _reminderId = 0;
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'expense_tracker',
      'Harcama Takibi',
      channelDescription: 'Bütçe uyarıları ve günlük hatırlatma',
    ),
    iOS: DarwinNotificationDetails(),
  );

  final _plugin = FlutterLocalNotificationsPlugin();

  Future<bool>? _ready;

  /// Sets the plugin up once; later calls share the same result. False where
  /// notifications are unavailable (e.g. desktop builds).
  Future<bool> init() => _ready ??= _init();

  Future<bool> _init() async {
    try {
      await _setUp();
      return true;
    } catch (e) {
      debugPrint('Notifications unavailable: $e');
      return false;
    }
  }

  Future<void> _setUp() async {
    // Parses the whole time zone database: kept off the launch path.
    tz_data.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (e) {
      // Falls back to UTC; reminder time may then be off.
      debugPrint('Timezone lookup failed: $e');
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Ask when the user turns a notification setting on, not at launch.
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  @override
  Future<bool> requestPermission() async {
    if (!await init()) return false;
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android != null) {
      return await android.requestNotificationsPermission() ?? false;
    }
    final ios = _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >();
    return await ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        false;
  }

  @override
  Future<void> show(int id, String title, String body) async {
    if (!await init()) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: _details,
    );
  }

  @override
  Future<void> scheduleDailyReminder(TimeOfDay time) async {
    if (!await init()) return;
    final now = tz.TZDateTime.now(tz.local);
    var next = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      time.hour,
      time.minute,
    );
    if (!next.isAfter(now)) next = next.add(const Duration(days: 1));
    await _plugin.zonedSchedule(
      id: _reminderId,
      title: 'Harcamalarını girdin mi?',
      body: 'Bugünkü harcamalarını eklemeyi unutma.',
      scheduledDate: next,
      notificationDetails: _details,
      // Inexact: no exact-alarm permission needed; may arrive a few minutes late.
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  @override
  Future<void> cancelDailyReminder() async {
    if (await init()) await _plugin.cancel(id: _reminderId);
  }
}
