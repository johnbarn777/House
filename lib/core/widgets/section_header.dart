import 'package:flutter/material.dart';
import '../theme/house_text.dart';
import '../theme/house_tokens.dart';

/// Section title above a [GroupedList], with optional trailing detail
/// such as "1 of 3 done".
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {this.detail, this.action, super.key});

  final String title;
  final String? detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.fromLTRB(Space.xs, 0, Space.xs, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: HouseText.title2.copyWith(color: c.ink),
              ),
            ),
          ),
          if (detail != null)
            Text(
              detail!,
              style: HouseText.subhead.copyWith(color: c.inkSecondary),
            ),
          ?action,
        ],
      ),
    );
  }
}
