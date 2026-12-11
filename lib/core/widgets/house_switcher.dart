import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../providers/houses_provider.dart';
import '../theme/house_tokens.dart';
import 'grouped_list.dart';
import 'house_sheet.dart';

const _add = '+add';

/// Lists the user's houses in a sheet and switches to the one they pick, or
/// opens Start to join or make another.
Future<void> showHouseSwitcher(BuildContext context, WidgetRef ref) async {
  final houses = ref.read(housesProvider).value ?? const [];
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
        ListRow(
          leading: Icon(Icons.add_rounded, color: sheet.colors.accent),
          title: 'Join or start a house',
          onTap: () => Navigator.pop(sheet, _add),
        ),
      ],
    ),
  );
  if (picked == _add) {
    if (context.mounted) context.push('/start');
  } else if (picked != null) {
    ref.read(currentHouseIdProvider.notifier).setHouseId(picked);
  }
}
