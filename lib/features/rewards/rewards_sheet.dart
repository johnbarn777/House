import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/models/user_profile.dart';
import '../../core/providers/user_provider.dart';
import '../../core/theme/house_text.dart';
import '../../core/theme/house_tokens.dart';
import '../../core/widgets/grouped_list.dart';
import '../../core/widgets/house_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/points_pill.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/undo_toast.dart';
import '../gamification/services/gamification_service.dart';
import 'rewards_model.dart';

/// Your points and what they buy. Opened from the points pill on Today,
/// the "All done" card and House → Rewards.
Future<void> showRewardsSheet(BuildContext context) => showHouseSheet<void>(
  context: context,
  title: 'Rewards',
  builder: (_) => const RewardsSheet(),
);

class RewardsSheet extends ConsumerStatefulWidget {
  const RewardsSheet({super.key});

  @override
  ConsumerState<RewardsSheet> createState() => _RewardsSheetState();
}

class _RewardsSheetState extends ConsumerState<RewardsSheet> {
  /// The item whose price was tapped once and now reads "Buy", like the
  /// App Store. A second tap buys it.
  String? _confirming;
  String? _buying;

  Future<void> _buy(UserProfile me, RewardItem item) async {
    setState(() => _buying = item.id);
    final ok = await ref
        .read(gamificationServiceProvider)
        .purchaseItem(userId: me.id, itemId: item.id, cost: item.cost);
    if (!mounted) return;
    setState(() {
      _buying = null;
      _confirming = null;
    });
    if (ok) HapticFeedback.mediumImpact();
    showUndoToast(
      context,
      ok ? 'You bought a ${item.name}' : "Couldn't buy that. Try again.",
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final me = ref.watch(currentUserProvider).value;
    if (me == null) {
      return const Padding(
        padding: EdgeInsets.all(Space.xxl),
        child: Center(child: CircularProgressIndicator.adaptive()),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: Space.xl),
          decoration: BoxDecoration(
            color: c.surfaceSecondary,
            borderRadius: BorderRadius.circular(Radii.group),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CoinIcon(size: 28),
                  const SizedBox(width: Space.s),
                  Text(
                    groupedNumber(me.doubloons),
                    key: const ValueKey('rewards-balance'),
                    style: HouseText.largeTitle.copyWith(
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: Space.xs),
              Text(
                'points to spend · ${groupedNumber(me.lifetimePoints)} '
                'earned in all',
                style: HouseText.footnote.copyWith(color: c.inkSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader('Spend points'),
        GroupedList(
          color: c.surfaceSecondary,
          children: [
            for (final item in rewardItems)
              _ItemRow(
                item: item,
                owned: me.inventory[item.id] ?? 0,
                affordable: me.doubloons >= item.cost,
                confirming: _confirming == item.id,
                busy: _buying == item.id,
                onPrice: () => setState(() => _confirming = item.id),
                onBuy: () => _buy(me, item),
              ),
          ],
        ),
        const SizedBox(height: Space.m),
        Text(
          'Use them from a chore: tap it, then Pass or Skip.',
          style: HouseText.footnote.copyWith(color: c.inkSecondary),
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.item,
    required this.owned,
    required this.affordable,
    required this.confirming,
    required this.busy,
    required this.onPrice,
    required this.onBuy,
  });

  final RewardItem item;
  final int owned;
  final bool affordable;
  final bool confirming;
  final bool busy;
  final VoidCallback onPrice;
  final VoidCallback onBuy;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListRow(
      title: item.name,
      subtitle: '${item.description}\n${ownedLabel(owned)}',
      trailing: PillButton(
        key: ValueKey('buy-${item.id}'),
        label: confirming ? 'Buy' : '${item.cost}',
        style: confirming ? PillStyle.filled : PillStyle.tinted,
        height: Sizes.minTouch,
        busy: busy,
        onPressed: !affordable
            ? null
            : confirming
            ? onBuy
            : onPrice,
      ),
      onTap: null,
      titleStyle: HouseText.body.copyWith(
        color: c.ink,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}
