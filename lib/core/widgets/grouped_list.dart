import 'package:flutter/material.dart';
import '../theme/house_text.dart';
import '../theme/house_tokens.dart';

/// A rounded group of rows on a surface, separated by hairlines
/// (iOS "inset grouped" list).
class GroupedList extends StatelessWidget {
  const GroupedList({
    required this.children,
    this.dividerIndent = Space.l,
    this.color,
    super.key,
  });

  final List<Widget> children;
  final double dividerIndent;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        rows.add(Divider(indent: dividerIndent, color: c.separator));
      }
      rows.add(children[i]);
    }
    return Material(
      color: color ?? c.surface,
      borderRadius: BorderRadius.circular(Radii.group),
      clipBehavior: Clip.antiAlias,
      child: Column(mainAxisSize: MainAxisSize.min, children: rows),
    );
  }
}

/// One row in a [GroupedList]. At least [Sizes.row] tall.
class ListRow extends StatelessWidget {
  const ListRow({
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.showChevron = false,
    this.titleStyle,
    this.destructive = false,
    this.subtitleMaxLines,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool showChevron;
  final TextStyle? titleStyle;
  final bool destructive;

  /// Trims the subtitle with an ellipsis past this many lines.
  final int? subtitleMaxLines;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final titleColor = destructive ? c.danger : c.ink;
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: Sizes.row),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: Space.l,
            vertical: Space.s,
          ),
          child: Row(
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(width: Space.m),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: (titleStyle ?? HouseText.body).copyWith(
                        color: titleColor,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        maxLines: subtitleMaxLines,
                        overflow: subtitleMaxLines == null
                            ? null
                            : TextOverflow.ellipsis,
                        style: HouseText.footnote.copyWith(
                          color: c.inkSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: Space.s),
                DefaultTextStyle.merge(
                  style: HouseText.body.copyWith(color: c.inkSecondary),
                  child: trailing!,
                ),
              ],
              if (showChevron) ...[
                const SizedBox(width: Space.xs),
                Icon(Icons.chevron_right_rounded, color: c.inkTertiary),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
