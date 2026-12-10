import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/houses_provider.dart';
import '../models/chore.dart';
import '../repositories/chores_repository.dart';
import '../../gamification/services/gamification_service.dart';

// Provides the list of chores for the current house
final choresProvider = StreamProvider<List<Chore>>((ref) {
  final houseId = ref.watch(currentHouseIdProvider);

  if (houseId == null) {
    return Stream.value([]);
  }

  final repository = ref.watch(choresRepositoryProvider);
  return repository.getChores(houseId);
});

/// Chore mutations. Local reminders are kept in sync separately by watching
/// [choresProvider], so these methods only touch Firestore.
class ChoreController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  ChoresRepository get _repo => ref.read(choresRepositoryProvider);

  Future<void> addChore(Chore chore) => _run(() => _repo.addChore(chore));

  Future<void> updateChore(Chore chore) => _run(() => _repo.updateChore(chore));

  Future<void> deleteChore(String choreId) =>
      _run(() => _repo.deleteChore(choreId));

  Future<void> completeChore(
    String choreId,
    String userId, {
    String? photoUrl,
    String? note,
  }) {
    return _run(() async {
      final chore = await _repo.completeChore(
        choreId,
        userId,
        photoUrl: photoUrl,
        note: note,
      );
      if (chore == null || chore.isCompleted) return;

      // Gamification must never block completing a chore.
      try {
        await ref
            .read(gamificationServiceProvider)
            .awardPoints(
              userId: userId,
              points: chore.points,
              doubloons: chore.points,
              reason: 'Completed chore: ${chore.title}',
            );
      } catch (e) {
        debugPrint('Gamification error: $e');
      }
    });
  }

  /// Reopens a finished chore and takes back the points it earned, so
  /// Done followed by Undo leaves the balance where it was.
  Future<void> uncompleteChore(String choreId) {
    return _run(() async {
      final chore = await _repo.getChore(choreId);
      if (chore == null || !chore.isCompleted) return;
      await _repo.uncompleteChore(choreId);
      final by = chore.completedBy;
      if (by == null) return;
      try {
        await ref
            .read(gamificationServiceProvider)
            .awardPoints(
              userId: by,
              points: -chore.points,
              doubloons: -chore.points,
              reason: 'Undid chore: ${chore.title}',
            );
      } catch (e) {
        // Someone else's balance can't be written from this device.
        debugPrint('Gamification error: $e');
      }
    });
  }

  Future<void> snoozeChore(
    String choreId,
    DateTime newDueDate,
    String reason,
  ) => _run(() => _repo.snoozeChore(choreId, newDueDate, reason));

  /// Spends a Pass (`veto_card`) to drop the user from a chore.
  Future<bool> usePass(String choreId, String userId) async {
    final consumed = await ref
        .read(gamificationServiceProvider)
        .consumeItem(userId: userId, itemId: 'veto_card');
    if (!consumed) return false;
    await _run(() => _repo.removeAssignee(choreId, userId));
    return !state.hasError;
  }

  /// Spends a Skip (`skip_pass`) to skip this occurrence of a repeating chore.
  Future<bool> useSkip(String choreId, String userId) async {
    final consumed = await ref
        .read(gamificationServiceProvider)
        .consumeItem(userId: userId, itemId: 'skip_pass');
    if (!consumed) return false;
    await _run(() => _repo.skipOccurrence(choreId));
    return !state.hasError;
  }

  Future<void> _run(Future<void> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(action);
  }
}

final choreControllerProvider = AsyncNotifierProvider<ChoreController, void>(
  ChoreController.new,
);
