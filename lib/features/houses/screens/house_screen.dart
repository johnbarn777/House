import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/house.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/providers/house_members_provider.dart';
import '../../../core/providers/houses_provider.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/house_avatar.dart';
import '../../../core/widgets/house_sheet.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../core/widgets/points_pill.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/undo_toast.dart';
import '../../chores/providers/chores_provider.dart';
import '../../fridge/providers/fridge_provider.dart';
import '../../gamification/widgets/quartermaster_store_dialog.dart';
import '../../house_notes/widgets/house_notes_module.dart';
import '../widgets/join_house_dialog.dart';

/// Everything the house shares: notes, people, the fridge, rewards and
/// settings. (Redesign Phase 1 version; Phase 3 adds the pinned note card,
/// the inline shopping list and weekly stats.)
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
          error: (_, _) => _Message(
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
                const SizedBox(height: Space.section),
                const HouseNotesModule(),
                const SizedBox(height: Space.section),
                _People(house: house),
                const SizedBox(height: Space.section),
                const _More(),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.house, required this.houses});

  final House house;
  final List<House> houses;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final count = house.members.length;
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
                InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _switchHouse(context, ref),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: Sizes.minTouch,
                    ),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            house.houseName,
                            style: HouseText.largeTitle.copyWith(color: c.ink),
                          ),
                        ),
                        const SizedBox(width: Space.xs),
                        Icon(Icons.expand_more_rounded, color: c.accent),
                      ],
                    ),
                  ),
                )
              else
                Text(
                  house.houseName,
                  style: HouseText.largeTitle.copyWith(color: c.ink),
                ),
            ],
          ),
        ),
        const SizedBox(width: Space.m),
        Material(
          color: c.surface,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: 'Invite someone',
            icon: const Icon(Icons.person_add_alt_1_outlined),
            onPressed: () => _invite(context, house),
          ),
        ),
      ],
    );
  }

  Future<void> _switchHouse(BuildContext context, WidgetRef ref) async {
    final currentId = ref.read(currentHouseIdProvider);
    final picked = await showHouseSheet<String>(
      context: context,
      title: 'Your houses',
      builder: (sheet) => GroupedList(
        color: sheet.colors.surfaceSecondary,
        children: [
          for (final h in houses)
            ListRow(
              title: h.houseName,
              subtitle:
                  '${h.members.length} ${h.members.length == 1 ? 'person' : 'people'}',
              trailing: h.id == currentId
                  ? Icon(Icons.check_rounded, color: sheet.colors.accent)
                  : null,
              onTap: () => Navigator.pop(sheet, h.id),
            ),
        ],
      ),
    );
    if (picked != null) {
      ref.read(currentHouseIdProvider.notifier).setHouseId(picked);
    }
  }

  Future<void> _invite(BuildContext context, House house) {
    return showHouseSheet<void>(
      context: context,
      title: 'Invite to ${house.houseName}',
      builder: (sheet) {
        final c = sheet.colors;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'They enter this code in House to join. The code never changes.',
              style: HouseText.subhead.copyWith(color: c.inkSecondary),
            ),
            const SizedBox(height: Space.xl),
            Text(
              house.id,
              textAlign: TextAlign.center,
              style: HouseText.largeTitle.copyWith(
                color: c.ink,
                fontSize: 40,
                letterSpacing: 7,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: Space.xl),
            PillButton(
              label: 'Copy code',
              icon: Icons.copy_rounded,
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
}

class _People extends ConsumerWidget {
  const _People({required this.house});

  final House house;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final membersAsync = ref.watch(houseMembersProvider);
    final names = ref.watch(memberNamesProvider);
    final chores = ref.watch(choresProvider).value ?? const [];

    int openFor(String id) => chores
        .where((ch) => !ch.isCompleted && ch.assignedToIds.contains(id))
        .length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('People'),
        membersAsync.when(
          loading: () => const GroupedList(
            children: [
              SizedBox(
                height: Sizes.row,
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
          ),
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
                    open: openFor(id),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.id,
    required this.name,
    required this.profile,
    required this.open,
  });

  final String id;
  final String name;
  final UserProfile? profile;
  final int open;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final points = profile?.doubloons ?? 0;
    return Semantics(
      label:
          '$name, $open open ${open == 1 ? 'chore' : 'chores'}, $points points',
      excludeSemantics: true,
      child: ListRow(
        leading: HouseAvatar(id: id, name: name, photoUrl: profile?.photoURL),
        title: name,
        titleStyle: HouseText.headline,
        subtitle: open == 0
            ? 'All caught up'
            : '$open open ${open == 1 ? 'chore' : 'chores'}',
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

class _More extends ConsumerWidget {
  const _More();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final toBuy = ref.watch(shoppingListProvider).length;
    Icon icon(IconData data) => Icon(data, color: c.accent);
    return GroupedList(
      dividerIndent: Space.l + 24 + Space.m,
      children: [
        ListRow(
          leading: icon(Icons.kitchen_outlined),
          title: 'Fridge',
          subtitle: toBuy == 0 ? 'Nothing to buy' : '$toBuy to buy',
          showChevron: true,
          onTap: () => context.push('/house/fridge'),
        ),
        ListRow(
          leading: icon(Icons.redeem_outlined),
          title: 'Rewards',
          subtitle: 'Spend your points',
          showChevron: true,
          onTap: () => showDialog(
            context: context,
            builder: (_) => const QuartermasterStoreDialog(),
          ),
        ),
        ListRow(
          leading: icon(Icons.settings_outlined),
          title: 'Settings',
          subtitle: 'Profile, houses and account',
          showChevron: true,
          onTap: () => context.push('/settings'),
        ),
      ],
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
        onPressed: () => showDialog(
          context: context,
          builder: (_) => const JoinHouseDialog(),
        ),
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
