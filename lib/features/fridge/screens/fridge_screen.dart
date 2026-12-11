import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/providers/houses_provider.dart';
import '../../../core/theme/house_text.dart';
import '../../../core/theme/house_tokens.dart';
import '../../../core/widgets/grouped_list.dart';
import '../../../core/widgets/house_sheet.dart';
import '../../../core/widgets/section_header.dart';
import '../../../core/widgets/undo_toast.dart';
import '../fridge_labels.dart';
import '../models/fridge_item.dart';
import '../providers/fridge_provider.dart';

/// Everything the house has, grouped by where it lives. The shopping list
/// itself lives on House; here you put things on it.
class FridgeScreen extends ConsumerWidget {
  const FridgeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final itemsAsync = ref.watch(fridgeItemsProvider);

    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        title: const Text('Fridge'),
        actions: [
          IconButton(
            tooltip: 'Add an item',
            icon: const Icon(Icons.add_rounded),
            onPressed: () => context.push('/fridge/add'),
          ),
        ],
      ),
      body: itemsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, _) => _Empty(
          title: "Couldn't load the fridge",
          body: 'Check your connection and try again.',
        ),
        data: (items) {
          if (items.isEmpty) {
            return const _Empty(
              title: 'Nothing here yet',
              body: 'Add what the house has, so nobody buys a third ketchup.',
            );
          }
          final byPlace = <StorageLocation, List<FridgeItem>>{};
          for (final item in items) {
            byPlace.putIfAbsent(item.location, () => []).add(item);
          }
          return ListView(
            padding: EdgeInsets.fromLTRB(
              Space.screen,
              Space.s,
              Space.screen,
              Space.section + MediaQuery.paddingOf(context).bottom,
            ),
            children: [
              for (final place in StorageLocation.values)
                if (byPlace[place] case final list?) ...[
                  // One place only: the page title already says it.
                  if (byPlace.length > 1)
                    SectionHeader(
                      locationLabel(place),
                      detail: '${list.length}',
                    ),
                  GroupedList(
                    children: [
                      for (final item
                          in list..sort(
                            (a, b) => a.name.toLowerCase().compareTo(
                              b.name.toLowerCase(),
                            ),
                          ))
                        _ItemRow(item: item),
                    ],
                  ),
                  const SizedBox(height: Space.section),
                ],
            ],
          );
        },
      ),
    );
  }
}

class _ItemRow extends ConsumerWidget {
  const _ItemRow({required this.item});

  final FridgeItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final onList = item.isOnShoppingList;
    final summary = fridgeItemSummary(item);
    return ListRow(
      title: item.name,
      subtitle: summary,
      titleStyle: item.status == StockStatus.outOfStock
          ? HouseText.body.copyWith(color: c.inkSecondary)
          : null,
      onTap: () => _openItem(context, ref, item),
      trailing: Semantics(
        button: true,
        toggled: onList,
        label: onList
            ? '${item.name} is on the shopping list'
            : 'Add ${item.name} to the shopping list',
        excludeSemantics: true,
        child: IconButton(
          tooltip: onList ? 'On the shopping list' : 'Add to shopping list',
          icon: Icon(
            onList
                ? Icons.shopping_cart_rounded
                : Icons.add_shopping_cart_rounded,
            color: onList ? c.accent : c.inkTertiary,
          ),
          onPressed: () => _toggleList(context, ref, item),
        ),
      ),
    );
  }
}

Future<void> _update(
  BuildContext context,
  WidgetRef ref,
  FridgeItem before,
  FridgeItem after,
  String toast,
) async {
  final houseId = ref.read(currentHouseIdProvider);
  if (houseId == null) return;
  final repo = ref.read(fridgeRepositoryProvider);
  try {
    await repo.updateFridgeItem(houseId, after);
  } catch (_) {
    if (context.mounted) showUndoToast(context, "Couldn't save. Try again.");
    return;
  }
  if (!context.mounted) return;
  showUndoToast(
    context,
    toast,
    onUndo: () => repo.updateFridgeItem(houseId, before),
  );
}

Future<void> _toggleList(BuildContext context, WidgetRef ref, FridgeItem item) {
  HapticFeedback.selectionClick();
  final on = !item.isOnShoppingList;
  return _update(
    context,
    ref,
    item,
    item.copyWith(isOnShoppingList: on),
    on ? 'Added ${item.name} to the list' : 'Took ${item.name} off the list',
  );
}

/// An item's sheet: how much is left, the shopping list, edit and delete.
Future<void> _openItem(BuildContext context, WidgetRef ref, FridgeItem item) {
  return showHouseSheet<void>(
    context: context,
    title: item.name,
    builder: (sheet) {
      final c = sheet.colors;
      void close() => Navigator.pop(sheet);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            [
              ?amountLabel(item),
              categoryLabel(item.category),
              locationLabel(item.location),
            ].join(' · '),
            style: HouseText.subhead.copyWith(color: c.inkSecondary),
          ),
          const SizedBox(height: Space.xl),
          Text(
            'HOW MUCH IS LEFT',
            style: HouseText.eyebrow.copyWith(color: c.inkSecondary),
          ),
          const SizedBox(height: Space.s),
          SegmentedButton<StockStatus>(
            showSelectedIcon: false,
            segments: [
              for (final s in StockStatus.values)
                ButtonSegment(
                  value: s,
                  label: Text(s == StockStatus.low ? 'Low' : statusLabel(s)),
                ),
            ],
            selected: {item.status},
            onSelectionChanged: (picked) {
              final status = picked.first;
              close();
              // Running out puts it on the list; that's why you'd mark it.
              final after = item.copyWith(
                status: status,
                isOnShoppingList: status == StockStatus.inStock
                    ? item.isOnShoppingList
                    : true,
              );
              _update(
                context,
                ref,
                item,
                after,
                status == StockStatus.inStock
                    ? '${item.name}: in stock'
                    : '${item.name}: ${statusLabel(status).toLowerCase()}, '
                          'added to the list',
              );
            },
          ),
          const SizedBox(height: Space.xxl),
          GroupedList(
            color: c.surfaceSecondary,
            dividerIndent: Space.l + 24 + Space.m,
            children: [
              ListRow(
                leading: Icon(
                  item.isOnShoppingList
                      ? Icons.remove_shopping_cart_outlined
                      : Icons.add_shopping_cart_rounded,
                  color: c.accent,
                ),
                title: item.isOnShoppingList
                    ? 'Take off the shopping list'
                    : 'Add to the shopping list',
                onTap: () {
                  close();
                  _toggleList(context, ref, item);
                },
              ),
              ListRow(
                leading: Icon(Icons.edit_outlined, color: c.accent),
                title: 'Edit',
                onTap: () {
                  close();
                  context.push('/fridge/edit', extra: item);
                },
              ),
              ListRow(
                leading: Icon(Icons.delete_outline_rounded, color: c.danger),
                title: 'Delete',
                destructive: true,
                onTap: () async {
                  close();
                  await _delete(context, ref, item);
                },
              ),
            ],
          ),
        ],
      );
    },
  );
}

Future<void> _delete(
  BuildContext context,
  WidgetRef ref,
  FridgeItem item,
) async {
  final houseId = ref.read(currentHouseIdProvider);
  if (houseId == null) return;
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text('Delete ${item.name}?'),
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
  if (ok != true) return;
  try {
    await ref.read(fridgeRepositoryProvider).deleteFridgeItem(houseId, item.id);
    if (context.mounted) showUndoToast(context, 'Deleted');
  } catch (_) {
    if (context.mounted) showUndoToast(context, "Couldn't delete. Try again.");
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Space.section),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.kitchen_outlined, size: 48, color: c.inkTertiary),
            const SizedBox(height: Space.l),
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
          ],
        ),
      ),
    );
  }
}
