import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/house_members_provider.dart';
import '../../core/providers/houses_provider.dart';
import '../../core/providers/user_provider.dart';
import '../../core/theme/house_text.dart';
import '../../core/theme/house_tokens.dart';
import '../../core/widgets/grouped_list.dart';
import '../../core/widgets/house_avatar.dart';
import '../../core/utils/reminder_text.dart';
import '../../core/widgets/house_switcher.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/points_pill.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/undo_toast.dart';
import '../chores/models/chore.dart';
import '../chores/providers/chores_provider.dart';
import '../house_notes/providers/house_notes_provider.dart';
import '../houses/screens/house_screen.dart' show openNoteSheet;
import '../rewards/rewards_model.dart';
import '../rewards/rewards_sheet.dart';
import '../time_off/time_off_model.dart';
import '../time_off/time_off_sheet.dart';
import 'chore_actions.dart';
import 'today_model.dart';
import 'widgets/chore_sheet.dart';

void _openRewards(BuildContext context) => showRewardsSheet(context);

/// What you should do now: one big card for your most urgent chore, the rest
/// of today, the week ahead and what the house has been up to.
class TodayScreen extends ConsumerStatefulWidget {
  const TodayScreen({
    this.choreId,
    this.action = ReminderAction.open,
    this.tapKey,
    super.key,
  });

  /// The chore a reminder pointed at. Once it loads, Today opens its sheet or
  /// does [action] (the reminder's Done, Snooze or Pass button).
  final String? choreId;
  final ReminderAction action;

  /// Different for every tap, so the same reminder can be acted on twice.
  final String? tapKey;

  @override
  ConsumerState<TodayScreen> createState() => _TodayScreenState();
}

class _TodayScreenState extends ConsumerState<TodayScreen> {
  String? _openedChoreId;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    ref.listen(choreControllerProvider, (_, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("That didn't save. Check your connection."),
          ),
        );
      }
    });

    final houseId = ref.watch(currentHouseIdProvider);
    final houses = ref.watch(housesProvider);
    final chores = ref.watch(choresProvider);
    final uid = ref.watch(authStateProvider).value?.uid;

    final Widget body;
    if (houses.isLoading || (houseId != null && chores.isLoading)) {
      body = const Center(child: CircularProgressIndicator.adaptive());
    } else if (houseId == null) {
      body = _NoHouse(onTap: () => context.push('/start'));
    } else if (chores.hasError || uid == null) {
      body = _Message(
        "Couldn't load chores. Check your connection.",
        color: c.inkSecondary,
      );
    } else {
      final list = chores.value ?? const <Chore>[];
      final now = DateTime.now();
      _maybeOpenChore(list);
      body = _TodayBody(
        view: buildToday(
          chores: list,
          uid: uid,
          now: now,
          notes: ref.watch(houseNotesProvider).value ?? const [],
          awayUntil: ref.watch(currentUserProvider).value?.awayUntil,
          awayIds: {
            for (final m in ref.watch(houseMembersProvider).value ?? const [])
              if (m.id != uid && m.isAwayAt(now)) m.id,
          },
        ),
      );
    }

    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(bottom: false, child: body),
    );
  }

  /// Handles the reminder that opened Today, once, after the frame.
  void _maybeOpenChore(List<Chore> chores) {
    final id = widget.choreId;
    final key = '$id ${widget.action.id} ${widget.tapKey}';
    if (id == null || key == _openedChoreId) return;
    final match = chores.where((c) => c.id == id);
    if (match.isEmpty) return;
    _openedChoreId = key;
    final chore = match.first;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _actOnReminder(chore);
    });
  }

  void _actOnReminder(Chore chore) {
    final actions = ChoreActions(context, ref);
    if (widget.action != ReminderAction.open && chore.isCompleted) {
      showUndoToast(context, '${chore.title} is already done');
      return;
    }
    switch (widget.action) {
      case ReminderAction.open:
        openChoreSheet(context, ref, chore);
      case ReminderAction.done:
        actions.complete(chore);
      case ReminderAction.snooze:
        actions.snooze(chore, snoozeOptions(chore, DateTime.now()).first);
      case ReminderAction.pass:
        final passes =
            ref.read(currentUserProvider).value?.inventory['veto_card'] ?? 0;
        if (passes > 0) {
          actions.usePass(chore);
        } else {
          openChoreSheet(context, ref, chore);
          showUndoToast(context, "You don't have a Pass right now");
        }
    }
  }
}

class _TodayBody extends ConsumerWidget {
  const _TodayBody({required this.view});

  final TodayView view;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final balance = ref.watch(currentUserProvider).value?.doubloons ?? 0;
    final actions = ChoreActions(context, ref);
    void open(Chore chore) => openChoreSheet(context, ref, chore);
    final uid = ref.watch(authStateProvider).value?.uid ?? '';
    final names = ref.watch(memberNamesProvider);
    String? cover(Chore chore) => coverLabel(chore, uid, names);

    return ListView(
      padding: const EdgeInsets.fromLTRB(
        Space.screen,
        Space.s,
        Space.screen,
        Sizes.tabBarClearance,
      ),
      children: [
        _Header(now: now, balance: balance),
        const SizedBox(height: Space.xl),
        AnimatedSwitcher(
          duration: Motion.standard,
          switchInCurve: Motion.curve,
          child: switch (view.heroKind) {
            HeroKind.away => _AwayCard(
              key: const ValueKey('away'),
              back: view.awayUntil!,
              now: now,
            ),
            HeroKind.clear => _ClearCard(
              key: const ValueKey('clear'),
              view: view,
              now: now,
              canShop: balance >= cheapestReward,
            ),
            _ => _HeroCard(
              key: ValueKey('hero-${view.hero!.id}'),
              chore: view.hero!,
              cover: cover(view.hero!),
              overdue: view.heroKind == HeroKind.overdue,
              now: now,
              onDone: () => actions.complete(view.hero!),
              onOpen: () => open(view.hero!),
            ),
          },
        ),
        if (view.alsoToday.isNotEmpty) ...[
          const SizedBox(height: Space.section),
          SectionHeader(
            'Also today',
            detail: '${view.doneToday} of ${view.totalToday} done',
          ),
          GroupedList(
            dividerIndent: 56,
            children: [
              for (final chore in view.alsoToday)
                _ChoreRow(
                  chore: chore,
                  cover: cover(chore),
                  now: now,
                  onToggle: () => chore.isCompleted
                      ? actions.reopen(chore)
                      : actions.complete(chore),
                  onTap: () => open(chore),
                ),
            ],
          ),
        ],
        if (view.thisWeek.isNotEmpty) ...[
          const SizedBox(height: Space.section),
          const SectionHeader('This week'),
          GroupedList(
            children: [
              for (final chore in view.thisWeek)
                _WeekRow(chore: chore, onTap: () => open(chore)),
            ],
          ),
        ],
        if (view.anytime.isNotEmpty) ...[
          const SizedBox(height: Space.section),
          const SectionHeader('Anytime'),
          GroupedList(
            dividerIndent: 56,
            children: [
              for (final chore in view.anytime)
                _ChoreRow(
                  chore: chore,
                  cover: cover(chore),
                  now: now,
                  onToggle: () => actions.complete(chore),
                  onTap: () => open(chore),
                ),
            ],
          ),
        ],
        if (view.activity.isNotEmpty) ...[
          const SizedBox(height: Space.section),
          const SectionHeader('Around the house'),
          _Activity(items: view.activity, now: now),
        ],
        const SizedBox(height: Space.section),
        GroupedList(
          children: [
            ListRow(
              leading: Icon(
                Icons.format_list_bulleted_rounded,
                color: context.colors.accent,
              ),
              title: 'All chores',
              subtitle: "Everyone's, including done",
              showChevron: true,
              onTap: () => context.push('/today/all'),
            ),
          ],
        ),
      ],
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.now, required this.balance});

  final DateTime now;
  final int balance;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final houses = ref.watch(housesProvider).value ?? const [];
    final houseId = ref.watch(currentHouseIdProvider);
    final house = houses.where((h) => h.id == houseId).firstOrNull;
    final name = ref.watch(currentUserProvider).value?.displayName?.trim();
    final first = (name == null || name.isEmpty) ? null : name.split(' ').first;
    final canSwitch = houses.length > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, Sizes.minTouch),
                    foregroundColor: c.accent,
                  ),
                  onPressed: canSwitch
                      ? () => showHouseSwitcher(context, ref)
                      : () => context.go('/house'),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          house?.houseName ?? 'House',
                          overflow: TextOverflow.ellipsis,
                          style: HouseText.subhead.copyWith(
                            color: c.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (canSwitch)
                        Icon(
                          Icons.expand_more_rounded,
                          size: 18,
                          color: c.accent,
                        ),
                    ],
                  ),
                ),
              ),
            ),
            PointsPill(points: balance, onTap: () => _openRewards(context)),
          ],
        ),
        const SizedBox(height: Space.xs),
        Text(
          longDate(now).toUpperCase(),
          style: HouseText.eyebrow.copyWith(color: c.inkSecondary),
        ),
        const SizedBox(height: 2),
        Semantics(
          header: true,
          child: Text(
            first == null ? greetingFor(now) : '${greetingFor(now)}, $first',
            style: HouseText.largeTitle.copyWith(color: c.ink),
          ),
        ),
      ],
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.chore,
    this.cover,
    required this.overdue,
    required this.now,
    required this.onDone,
    required this.onOpen,
    super.key,
  });

  final Chore chore;
  final String? cover;
  final bool overdue;
  final DateTime now;
  final VoidCallback onDone;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = overdue ? c.overdue : c.hero;
    final label = overdue
        ? 'OVERDUE · DUE ${(dueLabel(chore, now) ?? '').toUpperCase()}'
        : 'UP NEXT';
    final meta = [
      ?repeatLabel(chore.repeatSchedule),
      '+${chore.points} points',
      ?cover,
    ];
    if (!overdue) meta.insert(0, dueLabel(chore, now) ?? 'Anytime');

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Radii.hero),
        boxShadow: [
          BoxShadow(
            color: bg.withValues(alpha: 0.25),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(Space.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            button: true,
            label: '$label. ${chore.title}. Open details',
            excludeSemantics: true,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onOpen,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: HouseText.eyebrow.copyWith(
                      color: c.onHero.withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    chore.title,
                    style: HouseText.title.copyWith(color: c.onHero),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    meta.join(' · '),
                    style: HouseText.subhead.copyWith(
                      color: c.onHero.withValues(alpha: 0.82),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: Space.l),
          Row(
            children: [
              Expanded(
                child: PillButton(
                  label: 'Done · +${chore.points}',
                  background: c.onHero,
                  foreground: bg,
                  onPressed: onDone,
                ),
              ),
              const SizedBox(width: Space.s),
              PillButton(
                label: 'Later',
                background: c.onHero.withValues(alpha: 0.16),
                foreground: c.onHero,
                onPressed: onOpen,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Shown instead of your chores while you're on time off.
class _AwayCard extends ConsumerWidget {
  const _AwayCard({required this.back, required this.now, super.key});

  final DateTime back;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final me = ref.watch(currentUserProvider).value;
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Radii.hero),
      ),
      padding: const EdgeInsets.fromLTRB(Space.xl, 28, Space.xl, Space.xl),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: c.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.beach_access_rounded, size: 32, color: c.accent),
          ),
          const SizedBox(height: Space.m),
          Text(
            "You're on time off",
            style: HouseText.title.copyWith(color: c.ink),
          ),
          const SizedBox(height: Space.s),
          Text(
            '${backLabel(back, now)}. Your chores are open to the house '
            'and your reminders are paused.',
            textAlign: TextAlign.center,
            style: HouseText.subhead.copyWith(color: c.inkSecondary),
          ),
          const SizedBox(height: Space.l),
          PillButton(
            label: "I'm back",
            style: PillStyle.tinted,
            onPressed: me == null
                ? null
                : () => setTimeOff(context, ref, me, null),
          ),
        ],
      ),
    );
  }
}

class _ClearCard extends StatelessWidget {
  const _ClearCard({
    required this.view,
    required this.now,
    required this.canShop,
    super.key,
  });

  final TodayView view;
  final DateTime now;
  final bool canShop;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final next = view.nextUp;
    final lines = [
      view.doneToday == 0 ? 'Nothing due today.' : 'Nothing left for today.',
      if (view.earnedToday > 0) 'You earned ${view.earnedToday} points today.',
      next == null
          ? 'Nothing else this week.'
          : 'Next up: ${next.title}, ${dueLabel(next, now)}.',
    ];
    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(Radii.hero),
      ),
      padding: const EdgeInsets.fromLTRB(Space.xl, 28, Space.xl, Space.xl),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: c.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.check_rounded, size: 36, color: c.accent),
          ),
          const SizedBox(height: Space.m),
          Text('All done.', style: HouseText.title.copyWith(color: c.ink)),
          const SizedBox(height: Space.s),
          Text(
            lines.join(' '),
            textAlign: TextAlign.center,
            style: HouseText.subhead.copyWith(color: c.inkSecondary),
          ),
          if (canShop) ...[
            const SizedBox(height: Space.l),
            PillButton(
              label: 'Visit Rewards',
              onPressed: () => _openRewards(context),
            ),
          ],
        ],
      ),
    );
  }
}

class _ChoreRow extends StatelessWidget {
  const _ChoreRow({
    required this.chore,
    this.cover,
    required this.now,
    required this.onToggle,
    required this.onTap,
  });

  final Chore chore;
  final String? cover;
  final DateTime now;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final done = chore.isCompleted;
    final overdue =
        !done &&
        chore.dueDate != null &&
        chore.dueDate!.isBefore(DateTime(now.year, now.month, now.day));
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Row(
          children: [
            const SizedBox(width: 6),
            Semantics(
              button: true,
              checked: done,
              label: done
                  ? 'Mark not done: ${chore.title}'
                  : 'Mark done: ${chore.title}',
              excludeSemantics: true,
              child: InkResponse(
                onTap: onToggle,
                radius: 24,
                child: SizedBox.square(
                  dimension: Sizes.minTouch,
                  child: Center(
                    child: AnimatedContainer(
                      duration: Motion.fast,
                      curve: Motion.curve,
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: done ? c.accent : Colors.transparent,
                        border: done
                            ? null
                            : Border.all(color: c.inkTertiary, width: 1.5),
                      ),
                      child: done
                          ? Icon(
                              Icons.check_rounded,
                              size: 16,
                              color: c.onAccent,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: Space.xs),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.s),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chore.title,
                      style: HouseText.body.copyWith(
                        color: done ? c.inkSecondary : c.ink,
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: c.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [choreMeta(chore, now), ?cover].join(' · '),
                      style: HouseText.footnote.copyWith(
                        color: overdue ? c.danger : c.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: Space.s, right: Space.l),
              child: Text(
                '+${chore.points}',
                style: HouseText.subhead.copyWith(
                  color: done ? c.inkSecondary : c.points,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.chore, required this.onTap});

  final Chore chore;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                child: Text(
                  weekdayShort(chore.dueDate!),
                  style: HouseText.footnote.copyWith(
                    color: c.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: Space.s),
              Expanded(
                child: Text(
                  chore.title,
                  style: HouseText.callout.copyWith(color: c.ink),
                ),
              ),
              Text(
                '+${chore.points}',
                style: HouseText.subhead.copyWith(
                  color: c.points,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Activity extends ConsumerWidget {
  const _Activity({required this.items, required this.now});

  final List<HouseActivity> items;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final names = ref.watch(memberNamesProvider);
    return GroupedList(
      dividerIndent: Space.l + 32 + Space.m,
      children: [
        for (final item in items.take(5))
          ListRow(
            leading: HouseAvatar(
              id: item.userId,
              name: names[item.userId] ?? 'Housemate',
              size: 32,
            ),
            title: activityLine(item, names[item.userId] ?? 'Someone'),
            titleStyle: HouseText.subhead.copyWith(color: c.ink),
            trailing: Text(
              agoLabel(item.at, now),
              style: HouseText.footnote.copyWith(color: c.inkSecondary),
            ),
            onTap: item.note == null
                ? null
                : () => openNoteSheet(context, ref, item.note!),
          ),
      ],
    );
  }
}

class _NoHouse extends StatelessWidget {
  const _NoHouse({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('No house yet', style: HouseText.title.copyWith(color: c.ink)),
            const SizedBox(height: Space.s),
            Text(
              'Join your housemates with their code, or start a house and '
              'invite them.',
              textAlign: TextAlign.center,
              style: HouseText.subhead.copyWith(color: c.inkSecondary),
            ),
            const SizedBox(height: Space.xl),
            PillButton(label: 'Join or start a house', onPressed: onTap),
          ],
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(Space.xxl),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: HouseText.subhead.copyWith(color: color),
      ),
    ),
  );
}
