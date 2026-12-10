import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/date_utils.dart' as app_date_utils;
import '../models/chore.dart';
import '../../../core/providers/firebase_providers.dart';

final choresRepositoryProvider = Provider<ChoresRepository>((ref) {
  return ChoresRepository(ref.watch(firestoreProvider));
});

class ChoresRepository {
  final FirebaseFirestore _firestore;

  ChoresRepository(this._firestore);

  Stream<List<Chore>> getChores(String houseId) {
    return _firestore
        .collection('chores')
        .where('houseId', isEqualTo: houseId)
        .orderBy('dueDate', descending: false)
        .snapshots()
        .map((snapshot) {
          return snapshot.docs.map((doc) => Chore.fromFirestore(doc)).toList();
        });
  }

  Future<void> addChore(Chore chore) async {
    await _firestore.collection('chores').add(chore.toMap());
  }

  /// Adds several chores in one write, e.g. a new house's starter set.
  Future<void> addChores(List<Chore> chores) async {
    if (chores.isEmpty) return;
    final batch = _firestore.batch();
    for (final chore in chores) {
      batch.set(_firestore.collection('chores').doc(), chore.toMap());
    }
    await batch.commit();
  }

  Future<void> updateChore(Chore chore) async {
    await _firestore.collection('chores').doc(chore.id).update(chore.toMap());
  }

  Future<void> deleteChore(String choreId) async {
    await _firestore.collection('chores').doc(choreId).delete();
  }

  Future<Chore?> getChore(String choreId) async {
    final doc = await _firestore.collection('chores').doc(choreId).get();
    if (!doc.exists) return null;
    return Chore.fromFirestore(doc);
  }

  /// Marks a chore done. For repeating chores the next occurrence is created
  /// and linked so that undoing the completion can remove it again.
  Future<Chore?> completeChore(
    String choreId,
    String userId, {
    String? photoUrl,
    String? note,
  }) async {
    final docRef = _firestore.collection('chores').doc(choreId);
    final docSnapshot = await docRef.get();
    if (!docSnapshot.exists) return null;

    final chore = Chore.fromFirestore(docSnapshot);
    if (chore.isCompleted) return chore;

    String? nextOccurrenceId;
    if (chore.repeatSchedule != RepeatSchedule.none && chore.dueDate != null) {
      final nextChore = Chore(
        id: '',
        houseId: chore.houseId,
        title: chore.title,
        description: chore.description,
        assignedToIds: chore.assignedToIds,
        dueDate: _nextDueDate(chore),
        repeatSchedule: chore.repeatSchedule,
        points: chore.points,
      );
      final nextRef = await _firestore
          .collection('chores')
          .add(nextChore.toMap());
      nextOccurrenceId = nextRef.id;
    }

    await docRef.update({
      'isCompleted': true,
      'completedBy': userId,
      'completedAt': Timestamp.now(),
      'nextOccurrenceId': nextOccurrenceId,
      if (photoUrl != null) 'photoUrl': photoUrl,
      if (note != null) 'completionNote': note,
    });
    return chore;
  }

  Future<void> uncompleteChore(String choreId) async {
    final docRef = _firestore.collection('chores').doc(choreId);
    final docSnapshot = await docRef.get();
    if (!docSnapshot.exists) return;

    final nextId = docSnapshot.data()?['nextOccurrenceId'] as String?;
    if (nextId != null) {
      final next = await getChore(nextId);
      if (next != null && !next.isCompleted) {
        await _firestore.collection('chores').doc(nextId).delete();
      }
    }

    await docRef.update({
      'isCompleted': false,
      'completedBy': FieldValue.delete(),
      'completedAt': FieldValue.delete(),
      'photoUrl': FieldValue.delete(),
      'completionNote': FieldValue.delete(),
      'nextOccurrenceId': FieldValue.delete(),
    });
  }

  /// Removes [userId] from a chore's assignees (Veto Card).
  Future<void> removeAssignee(String choreId, String userId) async {
    await _firestore.collection('chores').doc(choreId).update({
      'assignedToIds': FieldValue.arrayRemove([userId]),
    });
  }

  /// Skips the current occurrence of a repeating chore by moving it to the
  /// next due date without completing it (Shore Leave).
  Future<void> skipOccurrence(String choreId) async {
    final chore = await getChore(choreId);
    if (chore == null ||
        chore.repeatSchedule == RepeatSchedule.none ||
        chore.dueDate == null) {
      return;
    }
    await _firestore.collection('chores').doc(choreId).update({
      'dueDate': Timestamp.fromDate(_nextDueDate(chore)),
    });
  }

  /// Next occurrence after the current due date, skipping any occurrences
  /// that are already in the past so an overdue chore doesn't spawn another
  /// overdue chore.
  DateTime _nextDueDate(Chore chore) {
    final now = DateTime.now();
    final startOfToday = DateTime(now.year, now.month, now.day);
    var next = app_date_utils.DateUtils.computeNextDue(
      chore.dueDate!,
      chore.repeatSchedule.name,
      1,
    );
    for (var i = 0; i < 400 && next.isBefore(startOfToday); i++) {
      next = app_date_utils.DateUtils.computeNextDue(
        next,
        chore.repeatSchedule.name,
        1,
      );
    }
    return next;
  }

  Future<void> snoozeChore(
    String choreId,
    DateTime newDueDate,
    String reason,
  ) async {
    final docRef = _firestore.collection('chores').doc(choreId);
    final docSnapshot = await docRef.get();

    if (!docSnapshot.exists) return;

    final chore = Chore.fromFirestore(docSnapshot);

    // Create Snooze Record
    final record = SnoozeRecord(
      snoozeDate: DateTime.now(),
      originalDueDate: chore.dueDate ?? DateTime.now(), // Fallback if none
      newDueDate: newDueDate,
      reason: reason,
    );

    await docRef.update({
      'dueDate': Timestamp.fromDate(newDueDate),
      'snoozeHistory': FieldValue.arrayUnion([record.toMap()]),
    });
  }
}
