import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/models/house.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/providers/auth_provider.dart';
import '../../../core/providers/house_members_provider.dart';
import '../../../core/providers/houses_provider.dart';
import '../../../core/providers/user_provider.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/house_avatar.dart';
import '../../../core/widgets/house_sheet.dart';
import '../../../core/widgets/house_switcher.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/points_pill.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/undo_toast.dart';
import '../../chores/providers/chores_provider.dart';
import '../../fridge/models/fridge_item.dart';
import '../../fridge/providers/fridge_provider.dart';
import '../../rewards/rewards_sheet.dart';
import '../../time_off/time_off_model.dart';
import '../../time_off/time_off_sheet.dart';
import '../invite.dart';
import '../../house_notes/models/house_note.dart';
import '../../house_notes/providers/house_notes_provider.dart';
import '../../add/add_model.dart';
import '../../add/add_sheet.dart';
import '../../today/widgets/chore_sheet.dart';
import '../house_model.dart';

/// Everything the house shares, in the order people reach for it: what
/// everyone must know (pinned notes), who's doing what, what to buy, the
/// rest of the notes, then your own things.
class HouseScreen extends ConsumerWidget {
  const HouseScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final housesAsync = ref.watch(housesProvider);
    final currentHouseId = ref.watch(currentHouseIdProvider);
    final c = context.colors;

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        bottom: false,
        child: housesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => const _Message(
            title: "Couldn't load your house",
            body: 'Check your connection and try again.',
          ),
          data: (houses) {
            if (houses.isEmpty) return const _NoHouse();
            final house = houses.firstWhere(
              (h) => h.id == currentHouseId,
              orElse: () => houses.first,
            );
            return ListView(
              padding: const EdgeInsets.fromLTRB(
                Space.screen,
                Space.s,
                Space.screen,
                Sizes.tabBarClearance,
              ),
              children: [
                _Header(house: house, houses: houses),
                const _PinnedNotes(),
                const SizedBox(height: Space.section),
                _People(house: house),
                const SizedBox(height: Space.section),
                const _ShoppingList(),
                const SizedBox(height: Space.section),
                const _Notes(),
                const SizedBox(height: Space.section),
                const _You(),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header and invite
// ---------------------------------------------------------------------------

class _Header extends ConsumerWidget {
  const _Header({required this.house, required this.houses});

  final House house;
  final List<House> houses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final count = house.members.length;
    final name = Text(
      house.houseName,
      style: HouseText.largeTitle.copyWith(color: c.ink),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$count ${count == 1 ? 'PERSON' : 'PEOPLE'} · CODE ${house.id}',
                style: HouseText.eyebrow.copyWith(color: c.inkSecondary),
              ),
              const SizedBox(height: 2),
              if (houses.length > 1)
                Semantics(
                  button: true,
                  hint: 'Switch house',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => showHouseSwitcher(context, ref),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minHeight: Sizes.minTouch,
                      ),
                      child: Row(
                        children: [
                          Flexible(child: name),
                          const SizedBox(width: Space.xs),
                          Icon(Icons.expand_more_rounded, color: c.accent),
                        ],
                      ),
                    ),
                  ),
                )
              else
                Semantics(header: true, child: name),
            ],
          ),
        ),
        const SizedBox(width: Space.m),
        Material(
          color: c.surface,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: 'Invite someone',
            icon: Icon(Icons.person_add_alt_1_outlined, color: c.accent),
            onPressed: () => showInviteSheet(context, house),
          ),
        ),
      ],
    );
  }
}

/// The house code, big enough to read across a room, with Share and Copy.
Future<void> showInviteSheet(BuildContext context, House house) {
  return showHouseSheet<void>(
    context: context,
    title: 'Invite to ${house.houseName}',
    builder: (sheet) {
      final c = sheet.colors;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'They choose Join a house and enter this code. It never changes.',
            style: HouseText.subhead.copyWith(color: c.inkSecondary),
          ),
          const SizedBox(height: Space.xl),
          Container(
            padding: const EdgeInsets.symmetric(vertical: Space.xl),
            decoration: BoxDecoration(
              color: c.surfaceSecondary,
              borderRadius: BorderRadius.circular(Radii.group),
            ),
            child: SelectableText(
              house.id,
              textAlign: TextAlign.center,
              style: HouseText.largeTitle.copyWith(
                color: c.ink,
                fontSize: 40,
                letterSpacing: 7,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: Space.xl),
          Builder(
            builder: (button) => PillButton(
              label: 'Share invite',
              icon: Icons.ios_share_rounded,
              expand: true,
              onPressed: () => shareInvite(button, house),
            ),
          ),
          const SizedBox(height: Space.s),
          PillButton(
            label: 'Copy code',
            icon: Icons.copy_rounded,
            style: PillStyle.tinted,
            expand: true,
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: house.id));
              if (sheet.mounted) {
                Navigator.pop(sheet);
                showUndoToast(context, 'Code copied');
              }
            },
          ),
        ],
      );
    },
  );
}

// ---------------------------------------------------------------------------
// Notes
// ---------------------------------------------------------------------------

/// Pinned notes as bright cards under the header: the one place the house
/// shouts.
class _PinnedNotes extends ConsumerWidget {
  const _PinnedNotes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(houseNotesProvider).value ?? const [];
    final pinned = splitNotes(notes).pinned;
    if (pinned.isEmpty) return const SizedBox.shrink();
    final names = ref.watch(memberNamesProvider);
    final now = DateTime.now();
    return Column(
      children: [
        for (final note in pinned) ...[
          const SizedBox(height: Space.xl),
          _PinnedCard(
            note: note,
            byline: noteByline(note, names[note.creatorId], now),
          ),
        ],
      ],
    );
  }
}

class _PinnedCard extends ConsumerWidget {
  const _PinnedCard({required this.note, required this.byline});

  final HouseNote note;
  final String byline;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final detail = [
      if (note.content.isNotEmpty) note.content,
      byline,
    ].join(' · ');
    return Semantics(
      button: true,
      label: 'Pinned note. ${note.title}. $detail',
      excludeSemantics: true,
      child: Material(
        color: c.pinned,
        borderRadius: BorderRadius.circular(Radii.group),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => openNoteSheet(context, ref, note),
          child: Padding(
            padding: const EdgeInsets.all(Space.l),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.push_pin_outlined,
                    size: 20,
                    color: c.onPinned.withValues(alpha: 0.75),
                  ),
                ),
                const SizedBox(width: Space.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        note.title.isEmpty ? note.content : note.title,
                        style: HouseText.headline.copyWith(color: c.onPinned),
                      ),
                      const SizedBox(height: Space.xs),
                      Text(
                        note.title.isEmpty ? byline : detail,
                        style: HouseText.subhead.copyWith(
                          color: c.onPinned.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Notes extends ConsumerWidget {
  const _Notes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final notesAsync = ref.watch(houseNotesProvider);
    final names = ref.watch(memberNamesProvider);
    final now = DateTime.now();
    final other = splitNotes(notesAsync.value ?? const []).other;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Notes',
          action: _HeaderButton(
            label: 'Add',
            tooltip: 'Add a note',
            onTap: () => showAddSheet(context, ref, kind: AddKind.note),
          ),
        ),
        GroupedList(
          children: [
            if (notesAsync.isLoading && other.isEmpty)
              const _LoadingRow()
            else if (other.isEmpty)
              ListRow(
                title: 'No notes',
                subtitle: 'Wi-Fi password, bin day, who has the spare key.',
                titleStyle: HouseText.body.copyWith(color: c.inkSecondary),
              )
            else
              for (final note in other)
                ListRow(
                  title: note.title.isEmpty ? note.content : note.title,
                  subtitle: [
                    if (note.title.isNotEmpty && note.content.isNotEmpty)
                      note.content,
                    noteByline(note, names[note.creatorId], now),
                  ].join('\n'),
                  leading: note.urgency == NoteUrgency.info
                      ? null
                      : Icon(Icons.error_outline_rounded, color: c.overdue),
                  onTap: () => openNoteSheet(context, ref, note),
                ),
          ],
        ),
      ],
    );
  }
}

/// A note's own sheet: read it in full, pin it, edit or delete it.
Future<void> openNoteSheet(
  BuildContext context,
  WidgetRef ref,
  HouseNote note,
) {
  final uid = ref.read(authStateProvider).value?.uid;
  final mine = note.creatorId == uid;
  final author = ref.read(memberNamesProvider)[note.creatorId];
  final controller = ref.read(houseNotesControllerProvider.notifier);

  Future<void> run(Future<void> Function() action, String done) async {
    try {
      await action();
      if (context.mounted) showUndoToast(context, done);
    } catch (_) {
      if (context.mounted) showUndoToast(context, "Couldn't save. Try again.");
    }
  }

  return showHouseSheet<void>(
    context: context,
    builder: (sheet) {
      final c = sheet.colors;
      void close() => Navigator.pop(sheet);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            note.title.isEmpty ? note.content : note.title,
            style: HouseText.title.copyWith(color: c.ink),
          ),
          const SizedBox(height: Space.xs),
          Text(
            noteByline(note, author, DateTime.now()),
            style: HouseText.subhead.copyWith(color: c.inkSecondary),
          ),
          if (note.title.isNotEmpty && note.content.isNotEmpty) ...[
            const SizedBox(height: Space.l),
            Text(note.content, style: HouseText.body.copyWith(color: c.ink)),
          ],
          const SizedBox(height: Space.xxl),
          GroupedList(
            color: c.surfaceSecondary,
            dividerIndent: Space.l + 24 + Space.m,
            children: [
              ListRow(
                leading: Icon(
                  note.isPinned
                      ? Icons.push_pin_rounded
                      : Icons.push_pin_outlined,
                  color: c.accent,
                ),
                title: note.isPinned ? 'Unpin' : 'Pin to the top',
                onTap: () {
                  close();
                  run(
                    () => controller.updateNote(
                      note.copyWith(isPinned: !note.isPinned),
                    ),
                    note.isPinned ? 'Unpinned' : 'Pinned',
                  );
                },
              ),
              if (mine)
                ListRow(
                  leading: Icon(Icons.edit_outlined, color: c.accent),
                  title: 'Edit',
                  onTap: () {
                    close();
                    showAddSheet(context, ref, note: note);
                  },
                ),
              if (mine)
                ListRow(
                  leading: Icon(Icons.delete_outline_rounded, color: c.danger),
                  title: 'Delete',
                  destructive: true,
                  onTap: () async {
                    close();
                    final ok = await _confirmDelete(context);
                    if (ok) {
                      await run(
                        () => controller.deleteNote(note.id),
                        'Deleted',
                      );
                    }
                  },
                ),
            ],
          ),
        ],
      );
    },
  );
}

Future<bool> _confirmDelete(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Delete this note?'),
      content: const Text('It goes for everyone in the house.'),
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
  return ok == true;
}

// ---------------------------------------------------------------------------
// People
// ---------------------------------------------------------------------------

class _People extends ConsumerWidget {
  const _People({required this.house});

  final House house;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final membersAsync = ref.watch(houseMembersProvider);
    final names = ref.watch(memberNamesProvider);
    final chores = ref.watch(choresProvider).value ?? const [];
    final week = buildPeopleWeek(
      chores: chores,
      memberIds: house.members,
      now: DateTime.now(),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('People', detail: 'Past 7 days'),
        membersAsync.when(
          loading: () => const GroupedList(children: [_LoadingRow()]),
          error: (_, _) => GroupedList(
            children: [
              ListRow(
                title: "Couldn't load everyone",
                subtitle: 'Check your connection.',
                titleStyle: HouseText.body.copyWith(color: c.danger),
              ),
            ],
          ),
          data: (profiles) {
            final byId = {for (final p in profiles) p.id: p};
            final ids = [...house.members]
              ..sort(
                (a, b) => (byId[b]?.doubloons ?? 0).compareTo(
                  byId[a]?.doubloons ?? 0,
                ),
              );
            return GroupedList(
              dividerIndent: Space.l + 40 + Space.m,
              children: [
                for (final id in ids)
                  _PersonRow(
                    id: id,
                    name: names[id] ?? 'Housemate',
                    profile: byId[id],
                    week: week[id] ?? PersonWeek.empty,
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PersonRow extends ConsumerWidget {
  const _PersonRow({
    required this.id,
    required this.name,
    required this.profile,
    required this.week,
  });

  final String id;
  final String name;
  final UserProfile? profile;
  final PersonWeek week;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    // Your own row follows your live profile, so time off shows at once.
    final me = ref.watch(currentUserProvider).value;
    final person = me != null && me.id == id ? me : profile;
    final points = person?.doubloons ?? 0;
    final next = week.next;
    final now = DateTime.now();
    final summary = person != null && person.isAwayAt(now)
        ? 'Time off · ${backLabel(person.awayUntil!, now)}'
        : personSummary(week);
    return Semantics(
      button: next != null,
      label: '$name. $summary. $points points',
      excludeSemantics: true,
      child: ListRow(
        leading: HouseAvatar(id: id, name: name, photoUrl: person?.photoURL),
        title: name,
        titleStyle: HouseText.headline,
        subtitle: summary,
        subtitleMaxLines: 1,
        onTap: next == null ? null : () => openChoreSheet(context, ref, next),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CoinIcon(size: 16),
            const SizedBox(width: 4),
            Text('$points', style: HouseText.headline.copyWith(color: c.ink)),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Shopping list
// ---------------------------------------------------------------------------

class _ShoppingList extends ConsumerWidget {
  const _ShoppingList();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final itemsAsync = ref.watch(fridgeItemsProvider);
    final toBuy = [...ref.watch(shoppingListProvider)]
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          'Shopping list',
          detail: toBuy.isEmpty ? null : '${toBuy.length} to buy',
        ),
        GroupedList(
          dividerIndent: Space.l + 22 + Space.m,
          children: [
            if (itemsAsync.isLoading && toBuy.isEmpty)
              const _LoadingRow()
            else if (toBuy.isEmpty)
              ListRow(
                title: 'Nothing to buy',
                titleStyle: HouseText.body.copyWith(color: c.inkSecondary),
              )
            else
              for (final item in toBuy) _ShoppingRow(item: item),
            ListRow(
              leading: Icon(Icons.kitchen_outlined, color: c.accent, size: 22),
              title: "What's in the fridge",
              showChevron: true,
              onTap: () => context.push('/house/fridge'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ShoppingRow extends ConsumerWidget {
  const _ShoppingRow({required this.item});

  final FridgeItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    return Semantics(
      button: true,
      label: '${item.name}. Tap when bought',
      excludeSemantics: true,
      child: ListRow(
        leading: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: c.inkTertiary, width: 1.5),
          ),
        ),
        title: item.name,
        onTap: () => _bought(context, ref),
      ),
    );
  }

  /// Off the list and back in stock, with Undo.
  Future<void> _bought(BuildContext context, WidgetRef ref) async {
    final houseId = ref.read(currentHouseIdProvider);
    if (houseId == null) return;
    final repo = ref.read(fridgeRepositoryProvider);
    HapticFeedback.lightImpact();
    final bought = item.copyWith(
      status: StockStatus.inStock,
      isOnShoppingList: false,
      lastPurchased: DateTime.now(),
    );
    try {
      await repo.updateFridgeItem(houseId, bought);
    } catch (_) {
      if (context.mounted) showUndoToast(context, "Couldn't save. Try again.");
      return;
    }
    if (!context.mounted) return;
    showUndoToast(
      context,
      'Bought ${item.name}',
      onUndo: () => repo.updateFridgeItem(houseId, item),
    );
  }
}

// ---------------------------------------------------------------------------
// You
// ---------------------------------------------------------------------------

class _You extends ConsumerWidget {
  const _You();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final me = ref.watch(currentUserProvider).value;
    final points = me?.doubloons;
    Icon icon(IconData data) => Icon(data, color: c.accent);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('You'),
        GroupedList(
          dividerIndent: Space.l + 24 + Space.m,
          children: [
            ListRow(
              leading: icon(Icons.redeem_outlined),
              title: 'Rewards',
              subtitle: points == null
                  ? 'Spend your points'
                  : 'You have $points points to spend',
              showChevron: true,
              onTap: () => showRewardsSheet(context),
            ),
            ListRow(
              leading: icon(Icons.beach_access_outlined),
              title: 'Time off',
              subtitle: me != null && me.isAwayAt(DateTime.now())
                  ? backLabel(me.awayUntil!, DateTime.now())
                  : 'Hand your chores to the house',
              showChevron: true,
              onTap: () => showTimeOffSheet(context),
            ),
            if (Theme.of(context).platform == TargetPlatform.iOS)
              ListRow(
                leading: icon(Icons.notifications_none_rounded),
                title: 'Reminders',
                subtitle: 'Set in iPhone Settings',
                showChevron: true,
                onTap: () => launchUrl(Uri.parse('app-settings:')),
              ),
            ListRow(
              leading: icon(Icons.person_outline_rounded),
              title: 'Profile and account',
              subtitle: 'Name, photo, houses, sign out',
              showChevron: true,
              onTap: () => context.push('/settings'),
            ),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Small pieces
// ---------------------------------------------------------------------------

class _HeaderButton extends StatelessWidget {
  const _HeaderButton({
    required this.label,
    required this.tooltip,
    required this.onTap,
  });

  final String label;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Tooltip(
      message: tooltip,
      child: TextButton(
        onPressed: onTap,
        style: TextButton.styleFrom(
          minimumSize: const Size(Sizes.minTouch, Sizes.minTouch),
          padding: const EdgeInsets.symmetric(horizontal: Space.s),
          foregroundColor: c.accent,
          textStyle: HouseText.body.copyWith(fontWeight: FontWeight.w600),
        ),
        child: Text(label),
      ),
    );
  }
}

class _LoadingRow extends StatelessWidget {
  const _LoadingRow();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: Sizes.row,
      child: Center(
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
    );
  }
}

class _NoHouse extends StatelessWidget {
  const _NoHouse();

  @override
  Widget build(BuildContext context) {
    return _Message(
      title: 'No house yet',
      body:
          'Join your housemates with their 6-character code, or start a '
          'new house.',
      action: PillButton(
        label: 'Join or start a house',
        onPressed: () => context.push('/start'),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body, this.action});

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.section),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: HouseText.title.copyWith(color: c.ink),
            ),
            const SizedBox(height: Space.s),
            Text(
              body,
              textAlign: TextAlign.center,
              style: HouseText.subhead.copyWith(color: c.inkSecondary),
            ),
            if (action != null) ...[const SizedBox(height: Space.xl), action!],
          ],
        ),
      ),
    );
  }
}
