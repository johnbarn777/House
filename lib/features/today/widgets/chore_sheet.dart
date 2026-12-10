import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/house_members_provider.dart';
import '../../../core/providers/user_provider.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/house_sheet.dart';
import '../../../core/widgets/pill_button.dart';
import '../../chores/models/chore.dart';
import '../../chores/screens/add_edit_chore_screen.dart';
import '../../chores/widgets/chore_completion_dialog.dart';
import '../chore_actions.dart';
import '../today_model.dart';

/// What the user picked in the chore sheet. The sheet only returns a choice;
/// the screen that opened it carries it out, so toasts and Undo still work
/// after the sheet is gone.
sealed class _Choice {
  const _Choice();
}

class _Done extends _Choice {
  const _Done();
}

class _DoneWithExtras extends _Choice {
  const _DoneWithExtras();
}

class _Reopen extends _Choice {
  const _Reopen();
}

class _Snooze extends _Choice {
  const _Snooze(this.option);
  final SnoozeOption option;
}

class _PickDate extends _Choice {
  const _PickDate();
}

class _Pass extends _Choice {
  const _Pass();
}

class _Skip extends _Choice {
  const _Skip();
}

class _Edit extends _Choice {
  const _Edit();
}

class _Delete extends _Choice {
  const _Delete();
}

/// Opens the sheet for [chore]: Done, snooze, Pass, Skip, edit and delete.
Future<void> openChoreSheet(
  BuildContext context,
  WidgetRef ref,
  Chore chore,
) async {
  final choice = await showHouseSheet<_Choice>(
    context: context,
    builder: (_) => _ChoreSheet(chore: chore),
  );
  if (choice == null || !context.mounted) return;
  final actions = ChoreActions(context, ref);
  switch (choice) {
    case _Done():
      await actions.complete(chore);
    case _DoneWithExtras():
      final extras = await showDialog<Map<String, String?>>(
        context: context,
        builder: (_) => ChoreCompletionDialog(choreId: chore.id),
      );
      if (extras == null || !context.mounted) return;
      await actions.complete(
        chore,
        photoUrl: extras['photoUrl'],
        note: extras['note'],
      );
    case _Reopen():
      await actions.reopen(chore);
    case _Snooze(:final option):
      await actions.snooze(chore, option);
    case _PickDate():
      final now = DateTime.now();
      final picked = await showDatePicker(
        context: context,
        initialDate: now.add(const Duration(days: 1)),
        firstDate: now,
        lastDate: now.add(const Duration(days: 365)),
        helpText: 'Move ${chore.title} to',
      );
      if (picked == null || !context.mounted) return;
      await actions.snooze(chore, SnoozeOption.date(picked));
    case _Pass():
      await actions.usePass(chore);
    case _Skip():
      await actions.useSkip(chore);
    case _Edit():
      await Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute<void>(
          builder: (_) => AddEditChoreScreen(chore: chore),
        ),
      );
    case _Delete():
      await actions.delete(chore);
  }
}

class _ChoreSheet extends ConsumerWidget {
  const _ChoreSheet({required this.chore});

  final Chore chore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final now = DateTime.now();
    final uid = ref.watch(authStateProvider).value?.uid;
    final names = ref.watch(memberNamesProvider);
    final inventory =
        ref.watch(currentUserProvider).value?.inventory ?? const {};
    final passes = inventory['veto_card'] ?? 0;
    final skips = inventory['skip_pass'] ?? 0;

    final canPass =
        !chore.isCompleted &&
        uid != null &&
        chore.assignedToIds.contains(uid) &&
        passes > 0;
    final canSkip =
        !chore.isCompleted &&
        chore.repeatSchedule != RepeatSchedule.none &&
        chore.dueDate != null &&
        skips > 0;

    void pick(_Choice choice) => Navigator.pop(context, choice);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            chore.title,
            style: HouseText.title.copyWith(color: c.ink),
          ),
        ),
        const SizedBox(height: Space.xs),
        Text(
          [choreMeta(chore, now), _owner(chore, uid, names)].join(' · '),
          style: HouseText.subhead.copyWith(color: c.inkSecondary),
        ),
        if (chore.description.isNotEmpty) ...[
          const SizedBox(height: Space.m),
          Text(
            chore.description,
            style: HouseText.callout.copyWith(color: c.ink),
          ),
        ],
        const SizedBox(height: Space.xl),
        if (chore.isCompleted) ...[
          Text(
            _doneBy(chore, uid, names, now),
            style: HouseText.subhead.copyWith(color: c.inkSecondary),
          ),
          const SizedBox(height: Space.m),
          PillButton(
            label: 'Mark as not done',
            style: PillStyle.tinted,
            expand: true,
            onPressed: () => pick(const _Reopen()),
          ),
        ] else ...[
          PillButton(
            label: 'Done · +${chore.points}',
            expand: true,
            onPressed: () => pick(const _Done()),
          ),
          const SizedBox(height: Space.xs),
          PillButton(
            label: 'Done, with a photo or note',
            style: PillStyle.plain,
            expand: true,
            onPressed: () => pick(const _DoneWithExtras()),
          ),
          const SizedBox(height: Space.l),
          Text(
            'NOT NOW? REMIND ME',
            style: HouseText.eyebrow.copyWith(color: c.inkSecondary),
          ),
          const SizedBox(height: Space.s),
          Row(
            children: [
              for (final (i, option) in snoozeOptions(chore, now).indexed) ...[
                if (i > 0) const SizedBox(width: Space.s),
                Expanded(
                  child: _Chip(
                    label: option.label,
                    onTap: () => pick(_Snooze(option)),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: Space.s),
          _Chip(label: 'Pick a date…', onTap: () => pick(const _PickDate())),
          if (canPass || canSkip) const SizedBox(height: Space.l),
          if (canPass)
            _ItemRow(
              title: 'Use a Pass',
              subtitle: 'Takes you off this chore. You have $passes.',
              onTap: () => pick(const _Pass()),
            ),
          if (canPass && canSkip) const SizedBox(height: Space.s),
          if (canSkip)
            _ItemRow(
              title: 'Use a Skip',
              subtitle:
                  'Skips this time. It comes back next round. You have $skips.',
              onTap: () => pick(const _Skip()),
            ),
        ],
        const SizedBox(height: Space.xl),
        GroupedList(
          color: c.surfaceSecondary,
          children: [
            ListRow(
              leading: Icon(Icons.edit_outlined, color: c.accent),
              title: 'Edit',
              onTap: () => pick(const _Edit()),
            ),
            ListRow(
              leading: Icon(Icons.delete_outline_rounded, color: c.danger),
              title: 'Delete',
              destructive: true,
              onTap: () => pick(const _Delete()),
            ),
          ],
        ),
        const SizedBox(height: Space.m),
        Text(
          'Worth ${chore.points} points.',
          textAlign: TextAlign.center,
          style: HouseText.footnote.copyWith(color: c.inkSecondary),
        ),
      ],
    );
  }

  static String _name(String id, String? uid, Map<String, String> names) =>
      id == uid ? 'you' : (names[id] ?? 'Housemate');

  /// "Yours", "Anyone's", "Sam's", "Yours and Sam's".
  static String _owner(Chore c, String? uid, Map<String, String> names) {
    final ids = c.assignedToIds;
    if (ids.isEmpty) return 'Anyone';
    if (ids.length == 1) {
      return ids.first == uid
          ? 'Yours'
          : "${names[ids.first] ?? 'Housemate'}'s";
    }
    final people = [
      if (ids.contains(uid)) 'You',
      for (final id in ids)
        if (id != uid) names[id] ?? 'Housemate',
    ];
    return '${people.sublist(0, people.length - 1).join(', ')} and ${people.last}';
  }

  static String _doneBy(
    Chore c,
    String? uid,
    Map<String, String> names,
    DateTime now,
  ) {
    final who = c.completedBy == null
        ? 'Someone'
        : _name(c.completedBy!, uid, names);
    final whoCap = '${who[0].toUpperCase()}${who.substring(1)}';
    final at = c.completedAt;
    if (at == null) return 'Done by $whoCap.';
    final when = agoLabel(at, now);
    return when == 'Now'
        ? 'Done by $whoCap just now.'
        : 'Done by $whoCap, ${when == 'Yesterday' ? 'yesterday' : '$when ago'}.';
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.surfaceSecondary,
      borderRadius: BorderRadius.circular(Radii.field),
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.field),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Text(
              label,
              style: HouseText.subhead.copyWith(
                color: c.ink,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(Radii.field),
      side: BorderSide(color: c.separator, width: 1.5),
    );
    return Material(
      shape: shape,
      color: Colors.transparent,
      child: InkWell(
        customBorder: shape,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.l,
            vertical: Space.m,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: HouseText.headline.copyWith(color: c.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: HouseText.footnote.copyWith(color: c.inkSecondary),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.inkTertiary),
            ],
          ),
        ),
      ),
    );
  }
}
