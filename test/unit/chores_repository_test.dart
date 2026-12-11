import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_app/features/chores/models/chore.dart';
import 'package:flutter_app/features/chores/repositories/chores_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late FakeFirebaseFirestore firestore;
  late ChoresRepository repo;

  setUp(() {
    firestore = FakeFirebaseFirestore();
    repo = ChoresRepository(firestore);
  });

  Future<String> addChore({
    RepeatSchedule repeat = RepeatSchedule.none,
    DateTime? due,
    List<String> assignees = const ['me', 'other'],
  }) async {
    final ref = await firestore.collection('chores').add(
      Chore(
        id: '',
        houseId: 'h',
        title: 'Dishes',
        assignedToIds: assignees,
        dueDate: due ?? DateTime.now().add(const Duration(days: 1)),
        repeatSchedule: repeat,
      ).toMap(),
    );
    return ref.id;
  }

  Future<List<Chore>> allChores() async {
    final snap = await firestore.collection('chores').get();
    return snap.docs.map(Chore.fromFirestore).toList();
  }

  test('completing a one-off chore marks it done', () async {
    final id = await addChore();
    final before = await repo.completeChore(id, 'me', note: 'shiny');

    expect(before!.isCompleted, isFalse);
    final chores = await allChores();
    expect(chores, hasLength(1));
    expect(chores.single.isCompleted, isTrue);
    expect(chores.single.completedBy, 'me');
    expect(chores.single.completionNote, 'shiny');
  });

  test('completing twice does not create extra occurrences', () async {
    final id = await addChore(repeat: RepeatSchedule.weekly);
    await repo.completeChore(id, 'me');
    final second = await repo.completeChore(id, 'me');

    expect(second!.isCompleted, isTrue);
    expect(await allChores(), hasLength(2));
  });

  test('repeating chore spawns the next occurrence, undo removes it', () async {
    final due = DateTime.now().add(const Duration(days: 1));
    final id = await addChore(repeat: RepeatSchedule.weekly, due: due);

    await repo.completeChore(id, 'me');
    var chores = await allChores();
    expect(chores, hasLength(2));
    final next = chores.firstWhere((c) => c.id != id);
    expect(next.isCompleted, isFalse);
    expect(next.assignedToIds, ['me', 'other']);
    expect(next.dueDate!.difference(due).inDays, 7);

    await repo.uncompleteChore(id);
    chores = await allChores();
    expect(chores, hasLength(1));
    expect(chores.single.isCompleted, isFalse);
  });

  test('overdue repeating chore skips to a future date', () async {
    final due = DateTime.now().subtract(const Duration(days: 10));
    final id = await addChore(repeat: RepeatSchedule.daily, due: due);

    await repo.completeChore(id, 'me');
    final next = (await allChores()).firstWhere((c) => c.id != id);
    final today = DateTime.now();
    expect(
      next.dueDate!.isBefore(DateTime(today.year, today.month, today.day)),
      isFalse,
    );
  });

  test('veto removes only that user', () async {
    final id = await addChore();
    await repo.removeAssignee(id, 'me');
    expect((await repo.getChore(id))!.assignedToIds, ['other']);
  });

  test('shore leave moves a repeating chore to its next date', () async {
    final due = DateTime.now().add(const Duration(days: 1));
    final id = await addChore(repeat: RepeatSchedule.weekly, due: due);

    await repo.skipOccurrence(id);
    final chore = await repo.getChore(id);
    expect(chore!.isCompleted, isFalse);
    expect(chore.dueDate!.difference(due).inDays, 7);
  });

  test('shore leave ignores one-off chores', () async {
    final due = DateTime.now().add(const Duration(days: 1));
    final id = await addChore(due: due);
    await repo.skipOccurrence(id);
    final stored = await firestore.collection('chores').doc(id).get();
    expect((stored['dueDate'] as Timestamp).toDate(), due);
  });

  test('snooze records history and moves the due date', () async {
    final id = await addChore();
    final newDate = DateTime.now().add(const Duration(days: 3));
    await repo.snoozeChore(id, newDate, 'Working late');

    final chore = await repo.getChore(id);
    expect(chore!.dueDate, newDate);
    expect(chore.snoozeHistory.single.reason, 'Working late');
  });
}
