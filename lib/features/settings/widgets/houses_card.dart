import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/house.dart';
import '../../../core/providers/firebase_providers.dart';
import '../../../core/providers/houses_provider.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/undo_toast.dart';
import '../../houses/widgets/join_house_dialog.dart';

/// The houses you're in. Tap one to switch to it; join another, or leave
/// the one you're in.
class HousesCard extends ConsumerWidget {
  const HousesCard({super.key, required this.userId, required this.houses});

  final String userId;
  final List<House> houses;

  Future<void> _leave(BuildContext context, WidgetRef ref, House house) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Leave ${house.houseName}?'),
        content: const Text(
          "You'll stop seeing its chores, notes and fridge. You can join "
          'again with its code.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Stay'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              'Leave',
              style: TextStyle(color: Theme.of(ctx).colorScheme.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref
          .read(firestoreProvider)
          .collection('houses')
          .doc(house.id)
          .update({
            'members': FieldValue.arrayRemove([userId]),
          });
      if (ref.read(currentHouseIdProvider) == house.id) {
        ref.read(currentHouseIdProvider.notifier).setHouseId(null);
      }
      if (context.mounted) showUndoToast(context, 'Left ${house.houseName}');
    } catch (_) {
      if (context.mounted) {
        showUndoToast(context, "Couldn't leave the house. Try again.");
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final currentId = ref.watch(currentHouseIdProvider);
    final current =
        houses.where((h) => h.id == currentId).firstOrNull ??
        houses.firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionHeader('Houses'),
        GroupedList(
          children: [
            for (final house in houses)
              Semantics(
                selected: house.id == current?.id,
                child: ListRow(
                  title: house.houseName,
                  subtitle:
                      '${house.members.length} '
                      '${house.members.length == 1 ? 'person' : 'people'} · '
                      'code ${house.id}',
                  trailing: house.id == current?.id
                      ? Icon(Icons.check_rounded, color: c.accent)
                      : null,
                  onTap: () => ref
                      .read(currentHouseIdProvider.notifier)
                      .setHouseId(house.id),
                ),
              ),
            ListRow(
              leading: Icon(Icons.add_rounded, color: c.accent),
              title: 'Join or start a house',
              onTap: () => showDialog(
                context: context,
                builder: (_) => const JoinHouseDialog(),
              ),
            ),
          ],
        ),
        if (current != null) ...[
          const SizedBox(height: Space.l),
          GroupedList(
            children: [
              ListRow(
                title: 'Leave ${current.houseName}',
                destructive: true,
                onTap: () => _leave(context, ref, current),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
