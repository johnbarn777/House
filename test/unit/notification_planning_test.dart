import 'package:flutter_app/core/services/notification_service.dart';
import 'package:flutter_app/core/utils/notification_quips.dart';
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
}
