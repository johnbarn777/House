import 'dart:ui';
import 'package:flutter/material.dart';
import '../theme/house_text.dart';
import '../theme/house_tokens.dart';

class HouseTab {
  const HouseTab(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Floating pill-shaped tab bar with a separate round + button.
class HouseTabBar extends StatelessWidget {
  const HouseTabBar({
    required this.tabs,
    required this.selectedIndex,
    required this.onSelect,
    required this.onAdd,
    this.addLabel = 'Add a chore, fridge item or note',
    super.key,
  });

  final List<HouseTab> tabs;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final VoidCallback onAdd;
  final String addLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, bottom > 0 ? bottom : 16),
      child: Row(
        children: [
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(Sizes.tabBar / 2),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1F000000),
                    blurRadius: 24,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Sizes.tabBar / 2),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    height: Sizes.tabBar,
                    color: c.surface.withValues(alpha: 0.88),
                    padding: const EdgeInsets.all(5),
                    child: Row(
                      children: [
                        for (var i = 0; i < tabs.length; i++)
                          Expanded(
                            child: _TabButton(
                              tab: tabs[i],
                              selected: i == selectedIndex,
                              onTap: () => onSelect(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            button: true,
            label: addLabel,
            excludeSemantics: true,
            child: Material(
              color: c.accent,
              shape: const CircleBorder(),
              elevation: 6,
              shadowColor: c.accent.withValues(alpha: 0.5),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onAdd,
                child: SizedBox.square(
                  dimension: Sizes.tabBar,
                  child: Icon(Icons.add_rounded, size: 30, color: c.onAccent),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final HouseTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final fg = selected ? c.accent : c.inkSecondary;
    return Semantics(
      selected: selected,
      button: true,
      label: tab.label,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: Motion.standard,
          curve: Motion.curve,
          decoration: BoxDecoration(
            color: selected ? c.accentSoft : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(tab.icon, size: 22, color: fg),
              const SizedBox(height: 2),
              Text(
                tab.label,
                style: HouseText.footnote.copyWith(
                  fontSize: 11,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
