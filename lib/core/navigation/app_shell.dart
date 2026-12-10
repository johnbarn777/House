import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/chores/screens/add_edit_chore_screen.dart';
import '../../features/house_notes/widgets/add_edit_note_dialog.dart';
import '../providers/houses_provider.dart';
import '../theme/house_tokens.dart';
import '../widgets/grouped_list.dart';
import '../widgets/house_sheet.dart';
import '../widgets/house_tab_bar.dart';
import '../widgets/undo_toast.dart';

const _tabs = [
  HouseTab('Today', Icons.check_circle_outline_rounded),
  HouseTab('House', Icons.home_outlined),
];

const _tabRoutes = ['/today', '/house'];

/// The two-tab frame around Today and House, with the floating tab bar and
/// the + button. Pages pushed on top (Settings, Fridge) cover it.
class ScaffoldWithNavBar extends ConsumerWidget {
  const ScaffoldWithNavBar({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.path;
    final index = location.startsWith('/house') ? 1 : 0;

    return Scaffold(
      backgroundColor: context.colors.background,
      extendBody: true,
      body: child,
      bottomNavigationBar: HouseTabBar(
        tabs: _tabs,
        selectedIndex: index,
        onSelect: (i) => context.go(_tabRoutes[i]),
        onAdd: () => showAddChooser(context, ref),
      ),
    );
  }
}

/// What the + button offers. Phase 4 replaces this with a single add sheet;
/// for now each choice opens the existing editor.
Future<void> showAddChooser(BuildContext context, WidgetRef ref) async {
  if (ref.read(currentHouseIdProvider) == null) {
    showUndoToast(context, 'Join or start a house first');
    return;
  }
  final choice = await showHouseSheet<String>(
    context: context,
    title: 'Add',
    builder: (sheetContext) => GroupedList(
      color: sheetContext.colors.surfaceSecondary,
      children: [
        ListRow(
          leading: Icon(
            Icons.check_circle_outline_rounded,
            color: sheetContext.colors.accent,
          ),
          title: 'Chore',
          subtitle: 'Something that needs doing',
          showChevron: true,
          onTap: () => Navigator.pop(sheetContext, 'chore'),
        ),
        ListRow(
          leading: Icon(
            Icons.kitchen_outlined,
            color: sheetContext.colors.accent,
          ),
          title: 'Fridge item',
          subtitle: 'Something you need to buy',
          showChevron: true,
          onTap: () => Navigator.pop(sheetContext, 'fridge'),
        ),
        ListRow(
          leading: Icon(
            Icons.sticky_note_2_outlined,
            color: sheetContext.colors.accent,
          ),
          title: 'Note',
          subtitle: 'Tell everyone in the house something',
          showChevron: true,
          onTap: () => Navigator.pop(sheetContext, 'note'),
        ),
      ],
    ),
  );
  if (!context.mounted) return;
  switch (choice) {
    case 'chore':
      Navigator.of(
        context,
        rootNavigator: true,
      ).push(MaterialPageRoute(builder: (_) => const AddEditChoreScreen()));
    case 'fridge':
      context.push('/fridge/add');
    case 'note':
      showDialog(context: context, builder: (_) => const AddEditNoteDialog());
  }
}
