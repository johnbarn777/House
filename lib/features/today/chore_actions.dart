import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/widgets/undo_toast.dart';
import '../chores/models/chore.dart';
import '../chores/providers/chores_provider.dart';
import 'today_model.dart';

/// The actions Today, the chore sheet and the All chores list share. Each one
/// confirms with a toast, with Undo where undoing is safe.
class ChoreActions {
  ChoreActions(this.context, this.ref);

  final BuildContext context;
  final WidgetRef ref;

  // The controller outlives the screen, so Undo still works after a pop.
  ChoreController get _controller => ref.read(choreControllerProvider.notifier);

  bool get _failed => ref.read(choreControllerProvider).hasError;

  String? get _uid => ref.read(authStateProvider).value?.uid;

  Future<void> complete(Chore chore, {String? photoUrl, String? note}) async {
    final uid = _uid;
    if (uid == null) return;
    final controller = _controller;
    HapticFeedback.lightImpact();
    await controller.completeChore(
      chore.id,
      uid,
      photoUrl: photoUrl,
      note: note,
    );
    if (_failed || !context.mounted) return;
    showUndoToast(
      context,
      '+${chore.points} · ${chore.title}',
      onUndo: () => controller.uncompleteChore(chore.id),
    );
  }

  Future<void> reopen(Chore chore) async {
    final controller = _controller;
    await controller.uncompleteChore(chore.id);
    if (_failed || !context.mounted) return;
    showUndoToast(context, 'Marked not done');
  }

  Future<void> snooze(Chore chore, SnoozeOption option) async {
    final controller = _controller;
    await controller.snoozeChore(chore.id, option.until, option.label);
    if (_failed || !context.mounted) return;
    // Undo puts the chore back exactly as it was, snooze history included.
    showUndoToast(
      context,
      option.toast,
      onUndo: () => controller.updateChore(chore),
    );
  }

  Future<void> usePass(Chore chore) async {
    final uid = _uid;
    if (uid == null) return;
    final ok = await _controller.usePass(chore.id, uid);
    if (!context.mounted) return;
    showUndoToast(
      context,
      ok
          ? 'Pass used. ${chore.title} is off your list.'
          : "Couldn't use your Pass. Try again.",
    );
  }

  Future<void> useSkip(Chore chore) async {
    final uid = _uid;
    if (uid == null) return;
    final ok = await _controller.useSkip(chore.id, uid);
    if (!context.mounted) return;
    showUndoToast(
      context,
      ok ? 'Skipped this time' : "Couldn't use your Skip. Try again.",
    );
  }

  Future<void> delete(Chore chore) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Delete "${chore.title}"?'),
        content: const Text(
          'It goes for everyone in the house. This can’t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Delete',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _controller.deleteChore(chore.id);
    if (_failed || !context.mounted) return;
    showUndoToast(context, 'Deleted');
  }
}

/// A snooze choice: where it moves the chore, and what to call it.
class SnoozeOption {
  const SnoozeOption(this.label, this.until, this.toast);

  /// A date the user picked.
  SnoozeOption.date(DateTime day)
    : label = shortDate(day),
      until = day,
      toast = 'Moved to ${shortDate(day)}';

  final String label;
  final DateTime until;
  final String toast;
}

/// "1 hour", "Tonight" (8 PM, only before 7 PM) and "Tomorrow" (same time
/// of day the chore was due, so date-only chores stay date-only).
List<SnoozeOption> snoozeOptions(Chore chore, DateTime now) {
  final due = chore.dueDate;
  final tomorrow = DateTime(
    now.year,
    now.month,
    now.day + 1,
    due?.hour ?? 0,
    due?.minute ?? 0,
  );
  return [
    SnoozeOption(
      '1 hour',
      now.add(const Duration(hours: 1)),
      'Snoozed for an hour',
    ),
    if (now.hour < 19)
      SnoozeOption(
        'Tonight',
        DateTime(now.year, now.month, now.day, 20),
        'Moved to tonight',
      ),
    SnoozeOption('Tomorrow', tomorrow, 'Moved to tomorrow'),
  ];
}
