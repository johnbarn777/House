import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../features/add/add_sheet.dart';
import '../theme/house_tokens.dart';
import '../widgets/house_tab_bar.dart';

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
        onAdd: () => showAddSheet(context, ref),
      ),
    );
  }
}
