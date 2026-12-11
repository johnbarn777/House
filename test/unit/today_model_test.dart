import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/house_notes/models/house_note.dart';
import 'package:flutter_app/features/today/today_model.dart';
import 'package:flutter_test/flutter_test.dart';

const me = 'me';
const sam = 'sam';

// Wednesday, December 9, 2026, 6:30 PM.
final now = DateTime(2026, 12, 9, 18, 30);
final today = DateTime(2026, 12, 9);

Chore chore(
  String id, {
  DateTime? due,
  List<String> to = const [me],
  bool done = false,
  String? by,
  DateTime? at,
  int points = 10,
  RepeatSchedule repeat = RepeatSchedule.none,
}) => Chore(
  id: id,
  houseId: 'h',
  title: id,
  dueDate: due,
  assignedToIds: to,
  isCompleted: done,
  completedBy: by,
  completedAt: at,
  points: points,
  repeatSchedule: repeat,
);

TodayView view(List<Chore> chores) =>
    buildToday(chores: chores, uid: me, now: now);

void main() {
  group('hero', () {
    test('is clear with no chores', () {
      final v = view([]);
      expect(v.heroKind, HeroKind.clear);
      expect(v.hero, isNull);
      expect(v.totalToday, 0);
    });

    test('picks the oldest overdue chore over anything due today', () {
      final v = view([
        chore('today', due: today),
        chore('two days', due: today.subtract(const Duration(days: 2))),
        chore('yesterday', due: today.subtract(const Duration(days: 1))),
      ]);
      expect(v.heroKind, HeroKind.overdue);
      expect(v.hero!.id, 'two days');
      expect(v.alsoToday.map((c) => c.id), ['yesterday', 'today']);
    });

    test('a chore due later today waits behind one due now', () {
      final v = view([
        chore('in an hour', due: now.add(const Duration(hours: 1))),
        chore('all day', due: today),
      ]);
      expect(v.heroKind, HeroKind.next);
      expect(v.hero!.id, 'all day');
    });

    test('a chore due later today is the hero when nothing else is', () {
      final v = view([chore('tonight', due: DateTime(2026, 12, 9, 20))]);
      expect(v.heroKind, HeroKind.next);
      expect(v.hero!.id, 'tonight');
    });

    test('ignores chores assigned only to someone else', () {
      final v = view([
        chore('sams', due: today, to: [sam]),
      ]);
      expect(v.heroKind, HeroKind.clear);
    });

    test('counts unassigned chores as yours', () {
      final v = view([chore('anyone', due: today, to: [])]);
      expect(v.hero!.id, 'anyone');
    });
  });

  group('today list and progress', () {
    test('finished chores stay on today, after open ones', () {
      final v = view([
        chore('open', due: today),
        chore('second', due: today),
        chore(
          'done',
          due: today,
          done: true,
          by: me,
          at: now.subtract(const Duration(hours: 2)),
          points: 25,
        ),
      ]);
      expect(v.hero!.id, 'open');
      expect(v.alsoToday.map((c) => c.id), ['second', 'done']);
      expect(v.doneToday, 1);
      expect(v.totalToday, 3);
      expect(v.earnedToday, 25);
    });

    test('chores finished yesterday do not count today', () {
      final v = view([
        chore(
          'old',
          done: true,
          by: me,
          at: today.subtract(const Duration(minutes: 1)),
        ),
      ]);
      expect(v.doneToday, 0);
      expect(v.earnedToday, 0);
      expect(v.heroKind, HeroKind.clear);
    });

    test('all done when every chore today is finished', () {
      final v = view([
        chore('done', due: today, done: true, by: me, at: now),
        chore('friday', due: DateTime(2026, 12, 11)),
      ]);
      expect(v.heroKind, HeroKind.clear);
      expect(v.doneToday, 1);
      expect(v.nextUp!.id, 'friday');
    });
  });

  group('this week and anytime', () {
    test('covers tomorrow through six days out, soonest first', () {
      final v = view([
        chore('sat', due: DateTime(2026, 12, 12)),
        chore('thu', due: DateTime(2026, 12, 10)),
        chore('next wed', due: DateTime(2026, 12, 16)),
        chore('tue', due: DateTime(2026, 12, 15)),
      ]);
      expect(v.thisWeek.map((c) => c.id), ['thu', 'sat', 'tue']);
    });

    test('chores without a date go to anytime', () {
      final v = view([chore('whenever')]);
      expect(v.anytime.map((c) => c.id), ['whenever']);
      expect(v.heroKind, HeroKind.clear);
    });
  });

  test('activity lists what others finished in the last day, newest first', () {
    final v = view([
      chore('mine', done: true, by: me, at: now),
      chore(
        'old',
        done: true,
        by: sam,
        at: now.subtract(const Duration(days: 2)),
      ),
      chore(
        'early',
        done: true,
        by: sam,
        at: now.subtract(const Duration(hours: 5)),
      ),
      chore(
        'late',
        done: true,
        by: sam,
        at: now.subtract(const Duration(hours: 1)),
      ),
    ]);
    expect(v.activity.map((a) => a.chore!.id), ['late', 'early']);
  });

  test('activity mixes in notes others left in the last day', () {
    HouseNote note(String id, String by, Duration ago, {String title = ''}) =>
        HouseNote(
          id: id,
          houseId: 'h',
          creatorId: by,
          title: title,
          content: 'Body $id',
          createdAt: now.subtract(ago),
        );
    final v = buildToday(
      chores: [
        chore(
          'Take out the trash',
          done: true,
          by: sam,
          at: now.subtract(const Duration(hours: 2)),
        ),
      ],
      notes: [
        note('key', sam, const Duration(hours: 1), title: 'Spare key'),
        note('mine', me, const Duration(minutes: 5)),
        note('stale', sam, const Duration(days: 3)),
        note('body', sam, const Duration(hours: 3)),
      ],
      uid: me,
      now: now,
    );
    expect(v.activity.map((a) => activityLine(a, 'Sam')), [
      'Sam left a note: Spare key',
      'Sam did take out the trash',
      'Sam left a note: Body body',
    ]);
  });

  test('lowerFirst leaves acronyms alone', () {
    expect(lowerFirst('Vacuum the stairs'), 'vacuum the stairs');
    expect(lowerFirst('TV stand'), 'TV stand');
  });

  group('labels', () {
    test('due labels read naturally', () {
      String? label(DateTime? d) => dueLabel(chore('x', due: d), now);
      expect(label(null), isNull);
      expect(label(today), 'Today');
      expect(label(DateTime(2026, 12, 9, 20)), 'Tonight, 8 PM');
      expect(label(DateTime(2026, 12, 9, 9, 30)), 'Today, 9:30 AM');
      expect(label(DateTime(2026, 12, 8)), 'Yesterday');
      expect(label(DateTime(2026, 12, 6)), '3 days ago');
      expect(label(DateTime(2026, 12, 10)), 'Tomorrow');
      expect(label(DateTime(2026, 12, 11)), 'Fri');
      expect(label(DateTime(2026, 12, 20)), 'Dec 20');
    });

    test('meta joins due and repeat', () {
      expect(
        choreMeta(chore('x', due: today, repeat: RepeatSchedule.daily), now),
        'Today · Daily',
      );
      expect(choreMeta(chore('x'), now), 'Anytime');
    });

    test('greeting and date', () {
      expect(greetingFor(DateTime(2026, 12, 9, 8)), 'Good morning');
      expect(greetingFor(DateTime(2026, 12, 9, 13)), 'Good afternoon');
      expect(greetingFor(now), 'Good evening');
      expect(longDate(now), 'Wednesday, December 9');
    });
  });
}
