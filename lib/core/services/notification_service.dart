import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_app/features/chores/models/chore.dart';
import '../utils/notification_quips.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

/// iOS keeps at most 64 pending local notifications per app. Each chore uses
/// up to five reminder stages, so we only schedule the soonest chores.
const int maxChoresWithReminders = 12;

/// Picks which chores should have reminders on this device: open chores with
/// a due date that are assigned to [userId], soonest first.
List<Chore> choresNeedingReminders(
  List<Chore> chores,
  String userId, {
  DateTime? now,
}) {
  final cutoff = (now ?? DateTime.now()).subtract(const Duration(days: 2));
  final mine =
      chores
          .where(
            (c) =>
                !c.isCompleted &&
                c.dueDate != null &&
                c.dueDate!.isAfter(cutoff) &&
                c.assignedToIds.contains(userId),
          )
          .toList()
        ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));
  return mine.take(maxChoresWithReminders).toList();
}

/// Stable 31-bit id for a chore's reminder stage (String.hashCode is not
/// guaranteed to be stable across app launches).
int notificationIdFor(String choreId, NotificationStage stage) {
  var hash = 0x811c9dc5;
  for (final unit in '$choreId#${stage.name}'.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xFFFFFFFF;
  }
  return hash & 0x7FFFFFFF;
}

class NotificationService {
  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  final StreamController<String> _onNotificationTapController =
      StreamController<String>.broadcast();

  Stream<String> get onNotificationTap => _onNotificationTapController.stream;

  bool _isInitialized = false;
  String? _lastSyncSignature;

  Future<void> initialize() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();
    try {
      final dynamic localTimezone = await FlutterTimezone.getLocalTimezone();
      final String timeZoneName = localTimezone is String
          ? localTimezone
          : localTimezone.identifier;
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      debugPrint('Could not set local location, defaulting to UTC: $e');
    }

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );

    // Permission is requested after sign-in, not on first launch.
    const iosSettings = DarwinInitializationSettings(
      requestSoundPermission: false,
      requestBadgePermission: false,
      requestAlertPermission: false,
      defaultPresentAlert: true,
      defaultPresentBadge: true,
      defaultPresentSound: true,
    );

    await _notificationsPlugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
      onDidReceiveNotificationResponse: (details) {
        if (details.payload != null) {
          _onNotificationTapController.add(details.payload!);
        }
      },
    );

    final launchDetails = await _notificationsPlugin
        .getNotificationAppLaunchDetails();
    final launchPayload = launchDetails?.notificationResponse?.payload;
    if ((launchDetails?.didNotificationLaunchApp ?? false) &&
        launchPayload != null) {
      scheduleMicrotask(() => _onNotificationTapController.add(launchPayload));
    }

    _isInitialized = true;
  }

  Future<void> requestPermissions() async {
    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);

    await _notificationsPlugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  /// Makes pending reminders match the current chore list for [userId].
  Future<void> syncChoreReminders(List<Chore> chores, String userId) async {
    if (!_isInitialized) return;
    final planned = choresNeedingReminders(chores, userId);
    final signature = planned
        .map((c) => '${c.id}|${c.title}|${c.dueDate!.toIso8601String()}')
        .join(';');
    if (signature == _lastSyncSignature) return;
    _lastSyncSignature = signature;

    await _notificationsPlugin.cancelAll();
    for (final chore in planned) {
      await _scheduleAllStages(chore);
    }
  }

  Future<void> cancelAll() async {
    _lastSyncSignature = null;
    if (!_isInitialized) return;
    await _notificationsPlugin.cancelAll();
  }

  Future<void> _scheduleAllStages(Chore chore) async {
    final dueDate = chore.dueDate!;
    await _scheduleStage(
      chore,
      NotificationStage.dayBefore,
      _setHour(dueDate.subtract(const Duration(days: 1)), 18),
    );
    await _scheduleStage(
      chore,
      NotificationStage.morning,
      _setHour(dueDate, 9),
    );
    await _scheduleStage(chore, NotificationStage.noon, _setHour(dueDate, 12));
    await _scheduleStage(
      chore,
      NotificationStage.evening,
      _setHour(dueDate, 19),
    );
    await _scheduleStage(
      chore,
      NotificationStage.dayAfter,
      _setHour(dueDate.add(const Duration(days: 1)), 9),
    );
  }

  Future<void> _scheduleStage(
    Chore chore,
    NotificationStage stage,
    DateTime scheduledDate,
  ) async {
    if (scheduledDate.isBefore(DateTime.now())) return;

    try {
      await _notificationsPlugin.zonedSchedule(
        notificationIdFor(chore.id, stage),
        'Chore: ${chore.title}',
        NotificationQuips.getQuip(stage, chore.title),
        tz.TZDateTime.from(scheduledDate, tz.local),
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'chores_channel',
            'Chores',
            channelDescription: 'Reminders for chores',
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: chore.id,
      );
    } catch (e) {
      debugPrint('Failed to schedule reminder for ${chore.id}: $e');
    }
  }

  DateTime _setHour(DateTime date, int hour) {
    return DateTime(date.year, date.month, date.day, hour);
  }
}
