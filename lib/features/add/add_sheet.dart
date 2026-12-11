import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/house_members_provider.dart';
import '../../core/providers/houses_provider.dart';
import '../../core/theme/house_text.dart';
import '../../core/theme/house_tokens.dart';
import '../../core/widgets/grouped_list.dart';
import '../../core/widgets/house_sheet.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/undo_toast.dart';
import '../chores/models/chore.dart';
import '../chores/providers/chores_provider.dart';
import '../fridge/fridge_labels.dart';
import '../fridge/models/fridge_item.dart';
import '../fridge/providers/fridge_provider.dart';
import '../house_notes/models/house_note.dart';
import '../house_notes/providers/house_notes_provider.dart';
import 'add_model.dart';

/// The one place things get made: a chore, something for the fridge, or a
/// note. Pass [chore] or [note] to edit it in the same sheet. When the sheet
/// saves, the screen underneath shows what happened.
Future<void> showAddSheet(
  BuildContext context,
  WidgetRef ref, {
  AddKind kind = AddKind.chore,
  Chore? chore,
  HouseNote? note,
}) async {
  if (ref.read(currentHouseIdProvider) == null) {
    showUndoToast(context, 'Join or start a house first');
    return;
  }
  final message = await showHouseSheet<String>(
    context: context,
    title: chore != null
        ? 'Edit chore'
        : note != null
        ? 'Edit note'
        : null,
    builder: (_) => AddSheet(
      kind: chore != null
          ? AddKind.chore
          : note != null
          ? AddKind.note
          : kind,
      chore: chore,
      note: note,
    ),
  );
  if (message != null && context.mounted) showUndoToast(context, message);
}

class AddSheet extends ConsumerStatefulWidget {
  const AddSheet({required this.kind, this.chore, this.note, super.key});

  final AddKind kind;
  final Chore? chore;
  final HouseNote? note;

  @override
  ConsumerState<AddSheet> createState() => _AddSheetState();
}

class _AddSheetState extends ConsumerState<AddSheet> {
  late AddKind _kind = widget.kind;
  late final _text = TextEditingController(
    text:
        widget.chore?.title ??
        (widget.note == null ? '' : noteText(widget.note!)),
  );
  bool _saving = false;

  late DateTime? _due;
  late RepeatSchedule _repeat;

  /// Who a chore is for; null until picked, which means you.
  Set<String>? _who;
  late int _points;

  StorageLocation _location = StorageLocation.fridge;
  FridgeCategory _category = FridgeCategory.other;
  bool _needToBuy = true;

  late bool _pinned = widget.note?.isPinned ?? false;
  late NoteUrgency _urgency = widget.note?.urgency ?? NoteUrgency.info;

  Set<String> _assignees(String? me) => _who ?? {?me};

  bool get _editing => widget.chore != null || widget.note != null;

  @override
  void initState() {
    super.initState();
    final chore = widget.chore;
    final now = DateTime.now();
    _due = chore != null
        ? chore.dueDate
        : DateTime(now.year, now.month, now.day);
    _repeat = chore?.repeatSchedule ?? RepeatSchedule.none;
    _who = chore?.assignedToIds.toSet();
    _points = chore?.points ?? defaultChorePoints;
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _fill(String value) {
    _text.value = TextEditingValue(
      text: value,
      selection: TextSelection.collapsed(offset: value.length),
    );
  }

  Future<void> _save() async {
    final text = _text.text.trim();
    if (text.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      final message = switch (_kind) {
        AddKind.chore => await _saveChore(text),
        AddKind.fridge => await _saveFridge(text),
        AddKind.note => await _saveNote(text),
      };
      if (mounted) Navigator.of(context).pop(message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showUndoToast(context, "Couldn't save. Try again.");
    }
  }

  Future<String> _saveChore(String title) async {
    final houseId = ref.read(currentHouseIdProvider)!;
    final old = widget.chore;
    final now = DateTime.now();
    final chore = Chore(
      id: old?.id ?? '',
      houseId: houseId,
      title: title,
      description: old?.description ?? '',
      // A repeating chore needs a first date to count from.
      dueDate:
          _due ??
          (_repeat == RepeatSchedule.none
              ? null
              : DateTime(now.year, now.month, now.day)),
      repeatSchedule: _repeat,
      assignedToIds: _assignees(
        ref.read(authStateProvider).value?.uid,
      ).toList(),
      isCompleted: old?.isCompleted ?? false,
      completedBy: old?.completedBy,
      completedAt: old?.completedAt,
      photoUrl: old?.photoUrl,
      completionNote: old?.completionNote,
      snoozeHistory: old?.snoozeHistory ?? const [],
      points: _points,
    );
    final controller = ref.read(choreControllerProvider.notifier);
    old == null
        ? await controller.addChore(chore)
        : await controller.updateChore(chore);
    if (ref.read(choreControllerProvider).hasError) throw StateError('save');
    return old == null ? 'Added $title' : 'Saved';
  }

  Future<String> _saveFridge(String name) async {
    final houseId = ref.read(currentHouseIdProvider)!;
    final repo = ref.read(fridgeRepositoryProvider);
    final items = ref.read(fridgeItemsProvider).value ?? const [];
    final existing = findItemNamed(items, name);
    if (existing != null) {
      if (!_needToBuy || existing.isOnShoppingList) {
        return existing.isOnShoppingList
            ? '${existing.name} is already on the list'
            : '${existing.name} is already in the ${locationLabel(existing.location).toLowerCase()}';
      }
      await repo.updateFridgeItem(
        houseId,
        existing.copyWith(isOnShoppingList: true),
      );
      return 'Added ${existing.name} to the list';
    }
    await repo.addFridgeItem(
      houseId,
      FridgeItem(
        id: '',
        name: name,
        category: _category,
        unit: '',
        location: _location,
        houseId: houseId,
        // On the list means you don't have it yet.
        status: _needToBuy ? StockStatus.outOfStock : StockStatus.inStock,
        isOnShoppingList: _needToBuy,
        lastPurchased: _needToBuy ? null : DateTime.now(),
      ),
    );
    return _needToBuy ? 'Added $name to the list' : 'Added $name';
  }

  Future<String> _saveNote(String text) async {
    final parts = splitNoteText(text);
    final controller = ref.read(houseNotesControllerProvider.notifier);
    final old = widget.note;
    if (old != null) {
      await controller.updateNote(
        old.copyWith(
          title: parts.title,
          content: parts.content,
          urgency: _urgency,
          isPinned: _pinned,
        ),
      );
    } else {
      await controller.addNote(
        HouseNote(
          id: '',
          houseId: ref.read(currentHouseIdProvider)!,
          creatorId: ref.read(authStateProvider).value!.uid,
          title: parts.title,
          content: parts.content,
          urgency: _urgency,
          isPinned: _pinned,
          createdAt: DateTime.now(),
        ),
      );
    }
    if (ref.read(houseNotesControllerProvider).hasError) {
      throw StateError('save');
    }
    return old == null ? 'Posted' : 'Saved';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final isNote = _kind == AddKind.note;
    final suggestions = _text.text.isEmpty && !_editing
        ? _suggestions()
        : const <String>[];
    final fridgeMatch = _kind == AddKind.fridge
        ? findItemNamed(
            ref.watch(fridgeItemsProvider).value ?? const [],
            _text.text,
          )
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!_editing) ...[
          SegmentedButton<AddKind>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: AddKind.chore, label: Text('Chore')),
              ButtonSegment(value: AddKind.fridge, label: Text('Fridge')),
              ButtonSegment(value: AddKind.note, label: Text('Note')),
            ],
            selected: {_kind},
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: Space.l),
        ],
        TextField(
          key: const ValueKey('add-text'),
          controller: _text,
          autofocus: !_editing,
          textCapitalization: TextCapitalization.sentences,
          minLines: isNote ? 3 : 1,
          maxLines: isNote ? 6 : 1,
          textInputAction: isNote
              ? TextInputAction.newline
              : TextInputAction.done,
          onSubmitted: isNote ? null : (_) => _save(),
          style: HouseText.body.copyWith(color: c.ink),
          decoration: InputDecoration(
            hintText: switch (_kind) {
              AddKind.chore => 'What needs doing?',
              AddKind.fridge => 'What do you need?',
              AddKind.note =>
                'What should everyone know?\nThe first line is the title.',
            },
            hintMaxLines: 2,
          ),
        ),
        AnimatedSize(
          duration: Motion.standard,
          curve: Motion.curve,
          alignment: Alignment.topCenter,
          child: suggestions.isEmpty
              ? const SizedBox(width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.only(top: Space.m),
                  child: Wrap(
                    spacing: Space.s,
                    runSpacing: Space.xs,
                    children: [
                      for (final s in suggestions)
                        ActionChip(
                          label: Text(s),
                          onPressed: () => _fill(s),
                          backgroundColor: c.accentSoft,
                          side: BorderSide.none,
                          shape: const StadiumBorder(),
                          labelStyle: HouseText.subhead.copyWith(
                            color: c.accent,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        const SizedBox(height: Space.l),
        GroupedList(
          color: c.surfaceSecondary,
          children: switch (_kind) {
            AddKind.chore => _choreOptions(),
            AddKind.fridge => _fridgeOptions(known: fridgeMatch != null),
            AddKind.note => _noteOptions(),
          },
        ),
        if (fridgeMatch != null && _needToBuy) ...[
          const SizedBox(height: Space.s),
          Text(
            fridgeMatch.isOnShoppingList
                ? '${fridgeMatch.name} is already on the list.'
                : '${fridgeMatch.name} is already in the ${locationLabel(fridgeMatch.location).toLowerCase()}. This puts it on the list.',
            style: HouseText.footnote.copyWith(color: c.inkSecondary),
          ),
        ],
        const SizedBox(height: Space.xl),
        PillButton(
          label: _buttonLabel(),
          expand: true,
          busy: _saving,
          onPressed: _text.text.trim().isEmpty ? null : _save,
        ),
      ],
    );
  }

  String _buttonLabel() {
    if (_editing) return 'Save';
    return switch (_kind) {
      AddKind.chore => 'Add chore',
      AddKind.fridge => _needToBuy ? 'Add to the list' : 'Add to the fridge',
      AddKind.note => 'Post note',
    };
  }

  List<String> _suggestions() {
    switch (_kind) {
      case AddKind.chore:
        final open = {
          for (final c in ref.watch(choresProvider).value ?? const <Chore>[])
            if (!c.isCompleted) c.title.trim().toLowerCase(),
        };
        return [
          for (final idea in choreIdeas)
            if (!open.contains(idea.toLowerCase())) idea,
        ];
      case AddKind.fridge:
        return recentBuys(ref.watch(fridgeItemsProvider).value ?? const []);
      case AddKind.note:
        return const [];
    }
  }

  List<Widget> _choreOptions() {
    final me = ref.watch(authStateProvider).value?.uid;
    final names = ref.watch(memberNamesProvider);
    final members = ref.watch(houseMembersProvider).value ?? const [];
    final now = DateTime.now();
    final whens = whenOptions(now);
    final who = _assignees(me);
    final dueDay = _due == null
        ? null
        : DateTime(_due!.year, _due!.month, _due!.day);
    final quick = whens.any((w) => w.$2 == dueDay);

    return [
      _MenuRow(
        icon: Icons.person_outline_rounded,
        title: 'Who',
        value: whoLabel(who, me, names),
        options: [
          _Option('Anyone', who.isEmpty, () => setState(() => _who = {})),
          if (me != null)
            _Option(
              'You',
              who.length == 1 && who.contains(me),
              () => setState(() => _who = {me}),
            ),
          for (final m in members)
            if (m.id != me)
              _Option(
                names[m.id] ?? 'Housemate',
                who.length == 1 && who.contains(m.id),
                () => setState(() => _who = {m.id}),
              ),
        ],
      ),
      _MenuRow(
        icon: Icons.event_outlined,
        title: 'When',
        value: whenLabel(_due, now),
        options: [
          for (final (label, day) in whens)
            _Option(
              label,
              quick && dueDay == day,
              () => setState(() => _due = day),
            ),
          _Option(
            quick ? 'Pick a date…' : whenLabel(_due, now),
            !quick,
            _pickDate,
          ),
        ],
      ),
      _MenuRow(
        icon: Icons.repeat_rounded,
        title: 'Repeats',
        value: repeatsLabel(_repeat),
        options: [
          for (final r in RepeatSchedule.values)
            _Option(
              repeatsLabel(r),
              _repeat == r,
              () => setState(() => _repeat = r),
            ),
        ],
      ),
      _MenuRow(
        icon: Icons.toll_outlined,
        title: 'Worth',
        value: '$_points points',
        options: [
          for (final p in chorePointOptions)
            _Option(
              '$p points',
              _points == p,
              () => setState(() => _points = p),
            ),
        ],
      ),
    ];
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _due ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null && mounted) setState(() => _due = picked);
  }

  /// Where and kind only matter for something new; a known item keeps its own.
  List<Widget> _fridgeOptions({required bool known}) => [
    _SwitchRow(
      icon: Icons.shopping_cart_outlined,
      title: 'Need to buy it',
      value: _needToBuy,
      onChanged: (v) => setState(() => _needToBuy = v),
    ),
    if (!known) ...[
      _MenuRow(
        icon: Icons.kitchen_outlined,
        title: 'Where it lives',
        value: locationLabel(_location),
        options: [
          for (final l in StorageLocation.values)
            _Option(
              locationLabel(l),
              _location == l,
              () => setState(() => _location = l),
            ),
        ],
      ),
      _MenuRow(
        icon: Icons.category_outlined,
        title: 'Kind',
        value: categoryLabel(_category),
        options: [
          for (final k in FridgeCategory.values)
            _Option(
              categoryLabel(k),
              _category == k,
              () => setState(() => _category = k),
            ),
        ],
      ),
    ],
  ];

  List<Widget> _noteOptions() => [
    _SwitchRow(
      icon: Icons.push_pin_outlined,
      title: 'Pin to the top',
      value: _pinned,
      onChanged: (v) => setState(() => _pinned = v),
    ),
    _MenuRow(
      icon: Icons.flag_outlined,
      title: 'Priority',
      value: _urgencyLabel(_urgency),
      options: [
        for (final u in NoteUrgency.values)
          _Option(
            _urgencyLabel(u),
            _urgency == u,
            () => setState(() => _urgency = u),
          ),
      ],
    ),
  ];

  static String _urgencyLabel(NoteUrgency u) => switch (u) {
    NoteUrgency.info => 'Normal',
    NoteUrgency.important => 'Important',
    NoteUrgency.urgent => 'Urgent',
  };
}

class _Option {
  const _Option(this.label, this.selected, this.onTap);

  final String label;
  final bool selected;
  final VoidCallback onTap;
}

/// A row that shows its current value and opens a menu of choices.
class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.options,
  });

  final IconData icon;
  final String title;
  final String value;
  final List<_Option> options;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return MenuAnchor(
      // Opens under the value it changes, the way iOS pull-down menus do;
      // Flutter slides it left to stay on screen.
      style: MenuStyle(
        alignment: AlignmentDirectional.bottomEnd,
        backgroundColor: WidgetStatePropertyAll(c.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        elevation: const WidgetStatePropertyAll(8),
        shape: const WidgetStatePropertyAll(
          RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(Radii.field)),
          ),
        ),
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(vertical: Space.xs),
        ),
      ),
      menuChildren: [
        for (final o in options)
          MenuItemButton(
            leadingIcon: SizedBox(
              width: 20,
              child: o.selected
                  ? Icon(Icons.check_rounded, size: 20, color: c.accent)
                  : null,
            ),
            onPressed: o.onTap,
            child: Text(o.label, style: HouseText.body.copyWith(color: c.ink)),
          ),
      ],
      builder: (context, controller, _) => ListRow(
        leading: Icon(icon, color: c.accent),
        title: title,
        onTap: () {
          FocusScope.of(context).unfocus();
          controller.isOpen ? controller.close() : controller.open();
        },
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(value, style: HouseText.body.copyWith(color: c.inkSecondary)),
            const SizedBox(width: Space.xs),
            Icon(Icons.unfold_more_rounded, size: 18, color: c.inkTertiary),
          ],
        ),
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListRow(
      leading: Icon(icon, color: c.accent),
      title: title,
      onTap: () => onChanged(!value),
      trailing: Switch.adaptive(
        value: value,
        activeTrackColor: c.accent,
        onChanged: onChanged,
      ),
    );
  }
}
