import 'package:flutter_app/core/services/notification_service.dart';
import 'package:flutter_app/core/utils/reminder_text.dart';
import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime(2026, 12, 9, 10);

  Chore chore(
    String id, {
    int dueInDays = 1,
    List<String> assignees = const ['me'],
    bool done = false,
    bool noDate = false,
  }) {
    return Chore(
      id: id,
      houseId: 'h',
      title: 'Chore $id',
      assignedToIds: assignees,
      isCompleted: done,
      dueDate: noDate ? null : now.add(Duration(days: dueInDays)),
    );
  }

  group('choresNeedingReminders', () {
    test('keeps only open, dated chores assigned to the user', () {
      final result = choresNeedingReminders(
        [
          chore('mine'),
          chore('theirs', assignees: ['other']),
          chore('unassigned', assignees: []),
          chore('done', done: true),
          chore('undated', noDate: true),
          chore('stale', dueInDays: -10),
        ],
        'me',
        now: now,
      );
      expect(result.map((c) => c.id), ['mine']);
    });

    test('sorts by due date and caps the count for the iOS limit', () {
      final chores = List.generate(20, (i) => chore('c$i', dueInDays: 20 - i));
      final result = choresNeedingReminders(chores, 'me', now: now);
      expect(result.length, maxChoresWithReminders);
      expect(result.first.id, 'c19');
      expect(result.length * NotificationStage.values.length, lessThan(64));
    });
  });

  group('notificationIdFor', () {
    test('is stable and positive', () {
      final id = notificationIdFor('abc', NotificationStage.morning);
      expect(id, notificationIdFor('abc', NotificationStage.morning));
      expect(id, greaterThanOrEqualTo(0));
      expect(id, lessThan(1 << 31));
    });

    test('differs per stage', () {
      final ids = NotificationStage.values
          .map((s) => notificationIdFor('abc', s))
          .toSet();
      expect(ids.length, NotificationStage.values.length);
    });
  });

  group('reminder wording', () {
    Chore trash({int hour = 0, int minute = 0}) => Chore(
      id: 't',
      houseId: 'h',
      title: 'Take out the trash',
      points: 15,
      dueDate: DateTime(2026, 12, 10, hour, minute),
    );

    test('a chore due by a time says so at every stage', () {
      final c = trash(hour: 20);
      expect(
        reminderBody(NotificationStage.dayBefore, c),
        'Due tomorrow by 8 PM',
      );
      expect(
        reminderBody(NotificationStage.morning, c),
        'Due today by 8 PM · +15 points',
      );
      expect(
        reminderBody(NotificationStage.noon, c),
        'Still to do today by 8 PM',
      );
      expect(reminderBody(NotificationStage.evening, c), 'Due today by 8 PM');
      expect(
        reminderBody(NotificationStage.dayAfter, c),
        'Overdue since yesterday',
      );
    });

    test('a chore due on a day, not a time', () {
      final c = trash();
      expect(
        reminderBody(NotificationStage.morning, c),
        'Due today · +15 points',
      );
      expect(
        reminderBody(NotificationStage.evening, c),
        'Due tonight · +15 points',
      );
    });

    test('clock times read like iOS', () {
      expect(clockTime(DateTime(2026, 1, 1, 0)), '12 AM');
      expect(clockTime(DateTime(2026, 1, 1, 8, 30)), '8:30 AM');
      expect(clockTime(DateTime(2026, 1, 1, 12, 5)), '12:05 PM');
      expect(clockTime(DateTime(2026, 1, 1, 20)), '8 PM');
    });
  });

  group('reminder buttons', () {
    test('action ids round-trip, and a body tap is open', () {
      for (final a in ReminderAction.values) {
        expect(ReminderAction.fromId(a.id), a);
      }
      expect(ReminderAction.fromId(null), ReminderAction.open);
      expect(ReminderAction.fromId('something-else'), ReminderAction.open);
    });

    test('every reminder offers Done, Snooze and Pass', () {
      expect(reminderButtons.map((b) => b.$1), [
        ReminderAction.done,
        ReminderAction.snooze,
        ReminderAction.pass,
      ]);
    });
  });
}
