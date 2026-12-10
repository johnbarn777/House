import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/house_notes/models/house_note.dart';
import 'package:flutter_app/features/houses/house_model.dart';
import 'package:flutter_test/flutter_test.dart';

final now = DateTime(2026, 12, 9, 18);

Chore chore(
  String title, {
  List<String> to = const [],
  DateTime? due,
  String? doneBy,
  DateTime? doneAt,
}) => Chore(
  id: title,
  houseId: 'h',
  title: title,
  assignedToIds: to,
  dueDate: due,
  isCompleted: doneBy != null,
  completedBy: doneBy,
  completedAt: doneAt,
);

HouseNote note(String title, DateTime at, {bool pinned = false}) => HouseNote(
  id: title,
  houseId: 'h',
  creatorId: 'sam',
  title: title,
  content: '',
  isPinned: pinned,
  createdAt: at,
);

void main() {
  group('buildPeopleWeek', () {
    test('counts only the past 7 days, per person', () {
      final week = buildPeopleWeek(
        chores: [
          chore(
            'a',
            doneBy: 'ava',
            doneAt: now.subtract(const Duration(hours: 2)),
          ),
          chore(
            'b',
            doneBy: 'ava',
            doneAt: now.subtract(const Duration(days: 6)),
          ),
          chore(
            'c',
            doneBy: 'ava',
            doneAt: now.subtract(const Duration(days: 8)),
          ),
          chore('d', doneBy: 'sam', doneAt: now),
        ],
        memberIds: ['ava', 'sam', 'leo'],
        now: now,
      );
      expect(week['ava']!.done, 2);
      expect(week['sam']!.done, 1);
      expect(week['leo']!.done, 0);
    });

    test('next is the soonest open chore, undated last', () {
      final week = buildPeopleWeek(
        chores: [
          chore('Someday', to: ['ava']),
          chore('Friday', to: ['ava'], due: DateTime(2026, 12, 11)),
          chore('Tomorrow', to: ['ava'], due: DateTime(2026, 12, 10)),
          chore('Done', to: ['ava'], due: DateTime(2026, 12, 1), doneBy: 'ava'),
          chore('Sams', to: ['sam'], due: DateTime(2026, 12, 9)),
        ],
        memberIds: ['ava', 'leo'],
        now: now,
      );
      expect(week['ava']!.next!.title, 'Tomorrow');
      expect(week['leo']!.next, isNull);
    });
  });

  test('personSummary', () {
    expect(personSummary(PersonWeek.empty), 'Nothing done yet · all caught up');
    expect(
      personSummary(PersonWeek(done: 3, next: chore('Vacuum'))),
      '3 done · next: Vacuum',
    );
  });

  test('splitNotes puts pinned apart, newest first', () {
    final split = splitNotes([
      note('old', DateTime(2026, 12, 1)),
      note('pin', DateTime(2026, 12, 2), pinned: true),
      note('new', DateTime(2026, 12, 8)),
    ]);
    expect(split.pinned.map((n) => n.title), ['pin']);
    expect(split.other.map((n) => n.title), ['new', 'old']);
  });

  test('sinceLabel', () {
    expect(sinceLabel(now, now), 'Just now');
    expect(sinceLabel(now.subtract(const Duration(minutes: 5)), now), '5m ago');
    expect(sinceLabel(now.subtract(const Duration(hours: 3)), now), '3h ago');
    expect(sinceLabel(DateTime(2026, 12, 8, 23), now), 'Yesterday');
    expect(sinceLabel(DateTime(2026, 12, 7, 9), now), 'Mon');
    expect(sinceLabel(DateTime(2026, 11, 20), now), 'Nov 20');
  });

  test('noteByline', () {
    expect(
      noteByline(note('x', DateTime(2026, 12, 8, 9)), 'Priya', now),
      'Priya, yesterday',
    );
    expect(noteByline(note('x', DateTime(2026, 11, 20)), null, now), 'Nov 20');
  });
}
