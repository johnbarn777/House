import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/houses_provider.dart';
import '../models/chore.dart';
import '../repositories/chores_repository.dart';
import '../../gamification/services/gamification_service.dart';

/// Points and doubloons earned for completing a chore.
const int chorePoints = 10;
const int choreDoubloons = 5;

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
              points: chorePoints,
              doubloons: choreDoubloons,
              reason: 'Completed chore: ${chore.title}',
            );
      } catch (e) {
        debugPrint('Gamification error: $e');
      }
    });
  }

  Future<void> uncompleteChore(String choreId) =>
      _run(() => _repo.uncompleteChore(choreId));

  Future<void> snoozeChore(
    String choreId,
    DateTime newDueDate,
    String reason,
  ) => _run(() => _repo.snoozeChore(choreId, newDueDate, reason));

  /// Spends a Veto Card to drop the user from a chore.
  Future<bool> useVetoCard(String choreId, String userId) async {
    final consumed = await ref
        .read(gamificationServiceProvider)
        .consumeItem(userId: userId, itemId: 'veto_card');
    if (!consumed) return false;
    await _run(() => _repo.removeAssignee(choreId, userId));
    return !state.hasError;
  }

  /// Spends a Shore Leave pass to skip this occurrence of a repeating chore.
  Future<bool> useShoreLeave(String choreId, String userId) async {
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
