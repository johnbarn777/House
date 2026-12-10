import '../../features/chores/models/chore.dart';

/// When a chore's reminders go off, relative to the day it's due.
enum NotificationStage { dayBefore, morning, noon, evening, dayAfter }

/// The buttons on a chore reminder. Each one opens the app and then acts,
/// so Firestore is only ever written from the app itself.
enum ReminderAction {
  open,
  done,
  snooze,
  pass;

  /// The id the notification button carries; [open] is a tap on the body.
  String get id => name;

  static ReminderAction fromId(String? id) => ReminderAction.values.firstWhere(
    (a) => a.id == id,
    orElse: () => ReminderAction.open,
  );
}

/// A tap on a chore reminder or one of its buttons.
class ReminderTap {
  const ReminderTap(this.choreId, [this.action = ReminderAction.open]);

  final String choreId;
  final ReminderAction action;
}

/// "8 PM", "8:30 AM".
String clockTime(DateTime t) {
  final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
  final minutes = t.minute == 0
      ? ''
      : ':${t.minute.toString().padLeft(2, '0')}';
  return '$hour$minutes ${t.hour < 12 ? 'AM' : 'PM'}';
}

/// The line under the chore's name in a reminder: when it's due, and what
/// it's worth while there's still time.
String reminderBody(NotificationStage stage, Chore chore) {
  final due = chore.dueDate;
  final timed = due != null && (due.hour != 0 || due.minute != 0);
  final by = timed ? ' by ${clockTime(due)}' : '';
  final worth = ' · +${chore.points} points';
  return switch (stage) {
    NotificationStage.dayBefore => 'Due tomorrow$by',
    NotificationStage.morning => 'Due today$by$worth',
    NotificationStage.noon => 'Still to do today$by',
    NotificationStage.evening => timed ? 'Due today$by' : 'Due tonight$worth',
    NotificationStage.dayAfter => 'Overdue since yesterday',
  };
}
