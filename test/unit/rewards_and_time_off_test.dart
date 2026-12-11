import 'package:flutter_app/core/services/notification_service.dart';
import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/rewards/rewards_model.dart';
import 'package:flutter_app/features/time_off/time_off_model.dart';
import 'package:flutter_app/features/today/today_model.dart';
import 'package:flutter_test/flutter_test.dart';

// Thursday, December 10, 2026, 3 PM.
final now = DateTime(2026, 12, 10, 15);
final today = DateTime(2026, 12, 10);

Chore chore(String id, {int due = 0, List<String> to = const ['me']}) => Chore(
  id: id,
  houseId: 'h',
  title: id,
  assignedToIds: to,
  dueDate: today.add(Duration(days: due)),
);

void main() {
  group('rewards', () {
    test('sells Pass and Skip, cheapest first, with their old ids', () {
      expect(rewardItems.map((i) => i.id), ['veto_card', 'skip_pass']);
      expect(cheapestReward, 150);
    });

    test('labels', () {
      expect(ownedLabel(0), 'None yet');
      expect(ownedLabel(2), 'You have 2');
      expect(groupedNumber(340), '340');
      expect(groupedNumber(1240), '1,240');
      expect(groupedNumber(1234567), '1,234,567');
    });
  });

  group('time off options', () {
    test('on a Thursday: today, the weekend and a week', () {
      final options = timeOffOptions(now);
      expect(options.map((o) => o.label), [
        'Just today',
        'Through the weekend',
        'A week',
      ]);
      expect(options[0].back, DateTime(2026, 12, 11));
      expect(options[1].back, DateTime(2026, 12, 14));
      expect(options[2].back, DateTime(2026, 12, 17));
    });

    test('no weekend option early in the week', () {
      final monday = DateTime(2026, 12, 7, 9);
      expect(timeOffOptions(monday).map((o) => o.label), [
        'Just today',
        'A week',
      ]);
    });

    test('on a Sunday the weekend ends tomorrow', () {
      final sunday = DateTime(2026, 12, 13, 9);
      expect(timeOffOptions(sunday)[1].back, DateTime(2026, 12, 14));
    });

    test('back labels', () {
      expect(backLabel(DateTime(2026, 12, 11), now), 'Back tomorrow');
      expect(backLabel(DateTime(2026, 12, 14), now), 'Back Monday');
      expect(backLabel(DateTime(2026, 12, 21), now), 'Back Dec 21');
    });
  });

  group('Today on time off', () {
    test('while you are away there is nothing for you', () {
      final v = buildToday(
        chores: [chore('dishes'), chore('vacuum', due: 2)],
        uid: 'me',
        now: now,
        awayUntil: DateTime(2026, 12, 14),
      );
      expect(v.heroKind, HeroKind.away);
      expect(v.hero, isNull);
      expect(v.alsoToday, isEmpty);
      expect(v.thisWeek, isEmpty);
      expect(v.awayUntil, DateTime(2026, 12, 14));
    });

    test('time off that has ended changes nothing', () {
      final v = buildToday(
        chores: [chore('dishes')],
        uid: 'me',
        now: now,
        awayUntil: today,
      );
      expect(v.heroKind, HeroKind.next);
      expect(v.awayUntil, isNull);
    });

    test("an away housemate's chores open up to you", () {
      final v = buildToday(
        chores: [
          chore('leos', to: const ['leo']),
          chore('shared', to: const ['leo', 'sam']),
        ],
        uid: 'me',
        now: now,
        awayIds: const {'leo'},
      );
      expect(v.hero!.id, 'leos');
      expect(v.alsoToday, isEmpty);
    });
  });

  test('no reminders for chores due during time off', () {
    final planned = choresNeedingReminders(
      [chore('during', due: 1), chore('after', due: 4)],
      'me',
      now: now,
      awayUntil: DateTime(2026, 12, 14),
    );
    expect(planned.map((c) => c.id), ['after']);
  });

  test('covered chores say whose they are', () {
    final names = {'leo': 'Leo', 'sam': 'Sam'};
    expect(
      coverLabel(chore('x', to: const ['leo']), 'me', names),
      'Covering for Leo',
    );
    expect(
      coverLabel(chore('x', to: const ['leo', 'sam']), 'me', names),
      'Covering for Leo and Sam',
    );
    expect(coverLabel(chore('x'), 'me', names), isNull);
    expect(coverLabel(chore('x', to: const []), 'me', names), isNull);
  });
}
