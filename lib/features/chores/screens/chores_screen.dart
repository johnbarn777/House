import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/house_members_provider.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/house_avatar.dart';
import '../../../core/widgets/section_header.dart';
import '../../today/today_model.dart';
import '../../today/widgets/chore_sheet.dart';
import '../models/chore.dart';
import '../providers/chores_provider.dart';

/// Every chore in the house, open ones by due date, then recently finished
/// ones. Reached from the bottom of Today; each row opens the chore sheet.
class ChoresScreen extends ConsumerWidget {
  const ChoresScreen({super.key});

  /// How many finished chores to list.
  static const doneShown = 20;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final chores = ref.watch(choresProvider);
    final uid = ref.watch(authStateProvider).value?.uid;
    final names = ref.watch(memberNamesProvider);
    final now = DateTime.now();

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(title: const Text('All chores')),
      body: chores.when(
        loading: () =>
            const Center(child: CircularProgressIndicator.adaptive()),
        error: (_, _) =>
            _message(context, "Couldn't load chores. Check your connection."),
        data: (list) {
          if (list.isEmpty) {
            return _message(
              context,
              'No chores yet. Tap + to add the first one.',
              title: 'All done',
            );
          }
          final open = list.where((c) => !c.isCompleted).toList();
          final done = list.where((c) => c.isCompleted).toList()
            ..sort((a, b) {
              final at = a.completedAt, bt = b.completedAt;
              if (at == null || bt == null) return at == null ? 1 : -1;
              return bt.compareTo(at);
            });

          ListRow row(Chore chore) {
            final who = _who(chore, uid, names);
            return ListRow(
              leading: chore.assignedToIds.length == 1
                  ? HouseAvatar(
                      id: chore.assignedToIds.first,
                      name: names[chore.assignedToIds.first] ?? 'Housemate',
                      size: 32,
                    )
                  : Icon(
                      chore.assignedToIds.isEmpty
                          ? Icons.groups_outlined
                          : Icons.people_outline_rounded,
                      color: c.inkSecondary,
                    ),
              title: chore.title,
              titleStyle: chore.isCompleted
                  ? HouseText.body.copyWith(
                      color: c.inkSecondary,
                      decoration: TextDecoration.lineThrough,
                      decorationColor: c.inkSecondary,
                    )
                  : null,
              subtitle: chore.isCompleted
                  ? [
                      'Done by ${_name(chore.completedBy, uid, names)}',
                      if (chore.completedAt != null)
                        agoLabel(chore.completedAt!, now),
                    ].join(' · ')
                  : '${choreMeta(chore, now)} · $who',
              trailing: Text(
                '+${chore.points}',
                style: HouseText.subhead.copyWith(
                  color: chore.isCompleted ? c.inkSecondary : c.points,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => openChoreSheet(context, ref, chore),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              Space.screen,
              Space.s,
              Space.screen,
              Space.section,
            ),
            children: [
              if (open.isNotEmpty) ...[
                SectionHeader('To do', detail: '${open.length}'),
                GroupedList(
                  dividerIndent: Space.l + 32 + Space.m,
                  children: [for (final chore in open) row(chore)],
                ),
              ],
              if (done.isNotEmpty) ...[
                const SizedBox(height: Space.section),
                const SectionHeader('Done'),
                GroupedList(
                  dividerIndent: Space.l + 32 + Space.m,
                  children: [
                    for (final chore in done.take(doneShown)) row(chore),
                  ],
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  static String _name(String? id, String? uid, Map<String, String> names) {
    if (id == null) return 'someone';
    if (id == uid) return 'you';
    return names[id] ?? 'Housemate';
  }

  /// "You", "Anyone", "Sam", "Sam +1".
  static String _who(Chore c, String? uid, Map<String, String> names) {
    final ids = c.assignedToIds;
    if (ids.isEmpty) return 'Anyone';
    final first = ids.contains(uid) ? 'You' : (names[ids.first] ?? 'Housemate');
    return ids.length == 1 ? first : '$first +${ids.length - 1}';
  }

  Widget _message(BuildContext context, String text, {String? title}) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (title != null) ...[
              Text(title, style: HouseText.title.copyWith(color: c.ink)),
              const SizedBox(height: Space.s),
            ],
            Text(
              text,
              textAlign: TextAlign.center,
              style: HouseText.subhead.copyWith(color: c.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
