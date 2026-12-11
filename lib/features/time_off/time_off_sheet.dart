import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/user_profile.dart';
import '../../core/providers/user_provider.dart';
import '../../core/services/users_repository.dart';
import '../../core/theme/house_text.dart';
import '../../core/theme/house_tokens.dart';
import '../../core/widgets/grouped_list.dart';
import '../../core/widgets/house_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/undo_toast.dart';
import 'time_off_model.dart';

/// Starts time off, or ends it.
Future<void> showTimeOffSheet(BuildContext context) => showHouseSheet<void>(
  context: context,
  title: 'Time off',
  builder: (_) => const _TimeOffSheet(),
);

/// Sets or clears time off and says so. Shared by the sheet and Today's
/// "I'm back" button.
Future<void> setTimeOff(
  BuildContext context,
  WidgetRef ref,
  UserProfile me,
  DateTime? back,
) async {
  final repo = ref.read(usersRepositoryProvider);
  final before = me.isAwayAt(DateTime.now()) ? me.awayUntil : null;
  try {
    await repo.setAwayUntil(me.id, back);
  } catch (_) {
    if (context.mounted) showUndoToast(context, "Couldn't save. Try again.");
    return;
  }
  if (!context.mounted) return;
  showUndoToast(
    context,
    back == null
        ? 'Welcome back'
        : 'Time off · ${backLabel(back, DateTime.now())}',
    onUndo: () => repo.setAwayUntil(me.id, before),
  );
}

class _TimeOffSheet extends ConsumerWidget {
  const _TimeOffSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final me = ref.watch(currentUserProvider).value;
    final now = DateTime.now();
    if (me == null) {
      return const Padding(
        padding: EdgeInsets.all(Space.xxl),
        child: Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    Future<void> choose(DateTime? back) async {
      Navigator.pop(context);
      await setTimeOff(context, ref, me, back);
    }

    Future<void> pickDate() async {
      final today = DateTime(now.year, now.month, now.day);
      final picked = await showDatePicker(
        context: context,
        helpText: 'Back on',
        initialDate: today.add(const Duration(days: 3)),
        firstDate: today.add(const Duration(days: 1)),
        lastDate: today.add(const Duration(days: 90)),
      );
      if (picked != null) await choose(picked);
    }

    final away = me.isAwayAt(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          away
              ? "You're on time off. ${backLabel(me.awayUntil!, now)}."
              : 'Going away? Your chores open up to the house while '
                    "you're gone, and your reminders stop.",
          style: HouseText.subhead.copyWith(color: c.inkSecondary),
        ),
        const SizedBox(height: Space.xl),
        if (away) ...[
          PillButton(
            label: "I'm back",
            expand: true,
            onPressed: () => choose(null),
          ),
          const SizedBox(height: Space.l),
          Text(
            'CHANGE THE DAY YOU’RE BACK',
            style: HouseText.eyebrow.copyWith(color: c.inkSecondary),
          ),
          const SizedBox(height: Space.s),
        ],
        GroupedList(
          color: c.surfaceSecondary,
          children: [
            for (final option in timeOffOptions(now))
              ListRow(
                title: option.label,
                trailing: Text(backLabel(option.back, now)),
                onTap: () => choose(option.back),
              ),
            ListRow(title: 'Pick a date', showChevron: true, onTap: pickDate),
          ],
        ),
      ],
    );
  }
}
