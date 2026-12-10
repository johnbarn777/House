import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/house.dart';
import '../../core/providers/auth_provider.dart';
import '../../core/providers/houses_provider.dart';
import '../../core/services/houses_repository.dart';
import '../../core/services/users_repository.dart';
import '../../core/theme/house_text.dart';
import '../../core/theme/house_tokens.dart';
import '../../core/widgets/grouped_list.dart';
import '../../core/widgets/house_avatar.dart';
import '../../core/widgets/house_logo.dart';
import '../../core/widgets/pill_button.dart';
import '../../core/widgets/section_header.dart';
import '../../core/widgets/undo_toast.dart';
import '../houses/invite.dart';
import '../add/add_model.dart' show repeatsLabel;
import '../chores/repositories/chores_repository.dart';
import 'start_model.dart';

enum _Step { choose, join, start, ready }

/// Where you land when you're signed in but in no house, and where
/// "Join or start a house" goes. [code] comes from an invite link and
/// opens straight on Join.
class StartScreen extends ConsumerStatefulWidget {
  const StartScreen({this.code, super.key});

  final String? code;

  @override
  ConsumerState<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends ConsumerState<StartScreen> {
  late _Step _step = widget.code == null ? _Step.choose : _Step.join;
  House? _made;

  void _go(_Step step) {
    FocusScope.of(context).unfocus();
    setState(() => _step = step);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final canClose = GoRouter.of(context).canPop();
    final back = _step == _Step.join || _step == _Step.start;

    final body = switch (_step) {
      _Step.choose => _ChooseStep(
        onJoin: () => _go(_Step.join),
        onStart: () => _go(_Step.start),
        showAccount: !canClose,
      ),
      _Step.join => _JoinStep(initialCode: widget.code),
      _Step.start => _StartStep(
        onCreated: (house) {
          _made = house;
          _go(_Step.ready);
        },
      ),
      _Step.ready => _ReadyStep(house: _made!),
    };

    return PopScope(
      canPop: !back,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && back) _go(_Step.choose);
      },
      child: Scaffold(
        backgroundColor: c.background,
        body: SafeArea(
          child: Column(
            children: [
              SizedBox(
                height: Sizes.minTouch,
                child: Row(
                  children: [
                    if (back)
                      IconButton(
                        tooltip: 'Back',
                        icon: Icon(Icons.chevron_left_rounded, color: c.accent),
                        iconSize: 32,
                        onPressed: () => _go(_Step.choose),
                      )
                    else if (_step == _Step.choose && canClose)
                      IconButton(
                        tooltip: 'Close',
                        icon: Icon(Icons.close_rounded, color: c.inkSecondary),
                        onPressed: () => context.pop(),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: Motion.sheet,
                  switchInCurve: Motion.curve,
                  switchOutCurve: Motion.curve,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: SlideTransition(
                      position: Tween(
                        begin: const Offset(0, 0.03),
                        end: Offset.zero,
                      ).animate(animation),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(key: ValueKey(_step), child: body),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepScaffold extends StatelessWidget {
  const _StepScaffold({
    required this.title,
    required this.children,
    this.subtitle,
    this.footer,
    this.leading,
  });

  final Widget? leading;
  final String title;
  final String? subtitle;
  final List<Widget> children;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      children: [
        Expanded(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(
              Space.xl,
              Space.s,
              Space.xl,
              Space.xxl,
            ),
            children: [
              if (leading != null) ...[
                leading!,
                const SizedBox(height: Space.xl),
              ],
              Text(title, style: HouseText.largeTitle.copyWith(color: c.ink)),
              if (subtitle != null) ...[
                const SizedBox(height: Space.s),
                Text(
                  subtitle!,
                  style: HouseText.body.copyWith(color: c.inkSecondary),
                ),
              ],
              const SizedBox(height: Space.xxl),
              ...children,
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.xl,
              Space.s,
              Space.xl,
              Space.l,
            ),
            child: footer,
          ),
      ],
    );
  }
}

class _ChooseStep extends StatelessWidget {
  const _ChooseStep({
    required this.onJoin,
    required this.onStart,
    required this.showAccount,
  });

  final VoidCallback onJoin;
  final VoidCallback onStart;
  final bool showAccount;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget icon(IconData data) => Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: c.accentSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Icon(data, color: c.accent, size: 22),
    );
    return _StepScaffold(
      leading: const Align(
        alignment: Alignment.centerLeft,
        child: HouseLogo(size: 64),
      ),
      title: 'Set up your house',
      subtitle:
          'Chores, the shopping list and notes, shared with the people you '
          'live with.',
      footer: showAccount
          ? TextButton(
              onPressed: () => context.push('/settings'),
              child: Text(
                'Profile and account',
                style: HouseText.subhead.copyWith(color: c.inkSecondary),
              ),
            )
          : null,
      children: [
        GroupedList(
          dividerIndent: 64,
          children: [
            ListRow(
              leading: icon(Icons.group_add_rounded),
              title: 'Join a house',
              subtitle: 'Use a code from a housemate',
              showChevron: true,
              onTap: onJoin,
            ),
            ListRow(
              leading: icon(Icons.add_home_rounded),
              title: 'Start a new house',
              subtitle: 'Then invite the people you live with',
              showChevron: true,
              onTap: onStart,
            ),
          ],
        ),
      ],
    );
  }
}

// Join

sealed class _Lookup {
  const _Lookup();
}

class _Idle extends _Lookup {
  const _Idle();
}

class _Checking extends _Lookup {
  const _Checking();
}

class _NotFound extends _Lookup {
  const _NotFound();
}

class _Failed extends _Lookup {
  const _Failed();
}

class _Found extends _Lookup {
  const _Found(this.house, this.names, {required this.member});

  final House house;
  final Map<String, String> names;
  final bool member;
}

class _JoinStep extends ConsumerStatefulWidget {
  const _JoinStep({this.initialCode});

  final String? initialCode;

  @override
  ConsumerState<_JoinStep> createState() => _JoinStepState();
}

class _JoinStepState extends ConsumerState<_JoinStep> {
  late final _code = TextEditingController(
    text: extractHouseCode(widget.initialCode ?? ''),
  );
  _Lookup _lookup = const _Idle();
  bool _joining = false;
  int _ticket = 0;

  @override
  void initState() {
    super.initState();
    if (_code.text.length == houseCodeLength) _check(_code.text);
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  void _changed(String code) {
    if (code.length == houseCodeLength) {
      _check(code);
    } else {
      _ticket++;
      if (_lookup is! _Idle) setState(() => _lookup = const _Idle());
    }
  }

  Future<void> _check(String code) async {
    final ticket = ++_ticket;
    setState(() => _lookup = const _Checking());
    _Lookup result;
    try {
      final house = await ref.read(housesRepositoryProvider).getHouse(code);
      if (house == null) {
        result = const _NotFound();
      } else {
        final me = ref.read(authStateProvider).value?.uid;
        final profiles = await ref
            .read(usersRepositoryProvider)
            .getUsers(house.members);
        result = _Found(house, {
          for (final p in profiles)
            p.id: (p.displayName?.trim().isNotEmpty ?? false)
                ? p.displayName!.trim()
                : 'Housemate',
        }, member: house.members.contains(me));
      }
    } catch (_) {
      result = const _Failed();
    }
    if (!mounted || ticket != _ticket) return;
    setState(() => _lookup = result);
    if (result is _Found) FocusScope.of(context).unfocus();
  }

  Future<void> _join(House house) async {
    final me = ref.read(authStateProvider).value?.uid;
    if (me == null) return;
    setState(() => _joining = true);
    try {
      final joined = await ref
          .read(housesRepositoryProvider)
          .joinHouse(house.id, me);
      if (!mounted) return;
      _open(joined, 'Welcome to ${joined.houseName}');
    } on HouseNotFound {
      if (mounted) setState(() => _lookup = const _NotFound());
    } catch (_) {
      if (mounted) showUndoToast(context, "Couldn't join. Try again.");
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  void _open(House house, String? message) {
    ref.read(currentHouseIdProvider.notifier).setHouseId(house.id);
    if (message != null) showUndoToast(context, message);
    context.go('/today');
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final lookup = _lookup;
    final Widget result = switch (lookup) {
      _Idle() => const SizedBox.shrink(key: ValueKey('idle')),
      _Checking() => const Padding(
        key: ValueKey('checking'),
        padding: EdgeInsets.all(Space.l),
        child: Center(
          child: SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
        ),
      ),
      _NotFound() => _Note(
        key: const ValueKey('missing'),
        text: 'No house has that code. Check it with your housemate.',
        color: c.danger,
      ),
      _Failed() => _Note(
        key: const ValueKey('failed'),
        text: "Couldn't check that code. Check your connection and try again.",
        color: c.danger,
      ),
      _Found(:final house, :final names) => _HousePreview(
        key: ValueKey('found-${house.id}'),
        house: house,
        names: names,
      ),
    };

    return _StepScaffold(
      title: 'Join a house',
      subtitle:
          'Ask someone in the house for the 6-character code. It\'s on '
          'their House tab.',
      footer: lookup is _Found
          ? PillButton(
              label: lookup.member
                  ? 'Open ${lookup.house.houseName}'
                  : 'Join ${lookup.house.houseName}',
              expand: true,
              busy: _joining,
              onPressed: lookup.member
                  ? () => _open(lookup.house, null)
                  : () => _join(lookup.house),
            )
          : null,
      children: [
        CodeBoxes(
          controller: _code,
          autofocus: widget.initialCode == null,
          onChanged: _changed,
        ),
        const SizedBox(height: Space.xl),
        AnimatedSwitcher(duration: Motion.standard, child: result),
        if (lookup is _Found && lookup.member)
          _Note(
            text: "You're already in ${lookup.house.houseName}.",
            color: c.inkSecondary,
          ),
      ],
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, required this.color, super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.s),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: HouseText.subhead.copyWith(color: color),
    ),
  );
}

class _HousePreview extends StatelessWidget {
  const _HousePreview({required this.house, required this.names, super.key});

  final House house;
  final Map<String, String> names;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final ids = house.members.where(names.containsKey).toList();
    final count = house.members.length;
    return GroupedList(
      children: [
        Padding(
          padding: const EdgeInsets.all(Space.l),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                house.houseName,
                style: HouseText.title2.copyWith(color: c.ink),
              ),
              const SizedBox(height: Space.xs),
              Text(
                '$count ${count == 1 ? 'person' : 'people'} · '
                '${namesLine([for (final id in ids) names[id]!])}',
                style: HouseText.subhead.copyWith(color: c.inkSecondary),
              ),
              if (ids.isNotEmpty) ...[
                const SizedBox(height: Space.m),
                SizedBox(
                  height: 36,
                  child: Stack(
                    children: [
                      for (final (i, id) in ids.take(6).indexed)
                        Positioned(
                          left: i * 26.0,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: c.surface, width: 2),
                            ),
                            child: HouseAvatar(
                              id: id,
                              name: names[id]!,
                              size: 32,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Six boxes for a house code. One hidden text field sits on top, so
/// typing, deleting and the long-press Paste menu all work as usual.
class CodeBoxes extends StatefulWidget {
  const CodeBoxes({
    required this.controller,
    required this.onChanged,
    this.autofocus = false,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final bool autofocus;

  @override
  State<CodeBoxes> createState() => _CodeBoxesState();
}

class _CodeBoxesState extends State<CodeBoxes> {
  final _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
    widget.controller.addListener(_rebuild);
  }

  void _rebuild() => setState(() {});

  @override
  void dispose() {
    widget.controller.removeListener(_rebuild);
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final code = widget.controller.text;
    final active = _focus.hasFocus ? code.length : -1;
    return Semantics(
      label: 'House code',
      value: code.split('').join(' '),
      textField: true,
      child: SizedBox(
        height: 60,
        child: Stack(
          children: [
            Row(
              children: [
                for (var i = 0; i < houseCodeLength; i++) ...[
                  if (i > 0) SizedBox(width: i == 3 ? Space.m : Space.s),
                  Expanded(
                    child: AnimatedContainer(
                      duration: Motion.fast,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(Radii.field),
                        border: Border.all(
                          color: i == active ? c.accent : c.separator,
                          width: i == active ? 2 : 1,
                        ),
                      ),
                      child: Text(
                        i < code.length ? code[i] : '',
                        style: HouseText.title.copyWith(color: c.ink),
                      ),
                    ),
                  ),
                ],
              ],
            ),
            Positioned.fill(
              child: ExcludeSemantics(
                child: TextField(
                  key: const ValueKey('house-code'),
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  autocorrect: false,
                  enableSuggestions: false,
                  showCursor: false,
                  textCapitalization: TextCapitalization.characters,
                  keyboardType: TextInputType.visiblePassword,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [_HouseCodeFormatter()],
                  onChanged: widget.onChanged,
                  style: const TextStyle(color: Colors.transparent),
                  decoration: const InputDecoration(
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    isCollapsed: true,
                    counterText: '',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HouseCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final code = extractHouseCode(newValue.text);
    return TextEditingValue(
      text: code,
      selection: TextSelection.collapsed(offset: code.length),
    );
  }
}

// Start

class _StartStep extends ConsumerStatefulWidget {
  const _StartStep({required this.onCreated});

  final ValueChanged<House> onCreated;

  @override
  ConsumerState<_StartStep> createState() => _StartStepState();
}

class _StartStepState extends ConsumerState<_StartStep> {
  late final _name = TextEditingController(
    text: suggestedHouseName(ref.read(authStateProvider).value?.displayName),
  );
  HomeSize _size = HomeSize.two;
  HomeType _type = HomeType.apartment;
  final _skipped = <String>{};
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _name.text.trim();
    final me = ref.read(authStateProvider).value?.uid;
    if (name.isEmpty || me == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      final house = await ref
          .read(housesRepositoryProvider)
          .createHouse(name: name, userId: me);
      ref.read(currentHouseIdProvider.notifier).setHouseId(house.id);
      final picked = starterChores(
        _size,
        _type,
      ).where((s) => !_skipped.contains(s.title)).toList();
      try {
        await ref
            .read(choresRepositoryProvider)
            .addChores(
              starterChoreDocs(
                picked: picked,
                houseId: house.id,
                userId: me,
                size: _size,
                now: DateTime.now(),
              ),
            );
      } catch (_) {
        if (mounted) {
          showUndoToast(
            context,
            "The starter chores didn't save. Add them with +.",
          );
        }
      }
      if (mounted) widget.onCreated(house);
    } catch (_) {
      if (mounted) {
        showUndoToast(context, "Couldn't start the house. Try again.");
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final chores = starterChores(_size, _type);
    final count = chores.where((s) => !_skipped.contains(s.title)).length;
    return _StepScaffold(
      title: 'Start a house',
      footer: ListenableBuilder(
        listenable: _name,
        builder: (context, _) => PillButton(
          label: count == 0
              ? 'Start house'
              : 'Start house with $count chore${count == 1 ? '' : 's'}',
          expand: true,
          busy: _busy,
          onPressed: _name.text.trim().isEmpty ? null : _create,
        ),
      ),
      children: [
        TextField(
          key: const ValueKey('house-name'),
          controller: _name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: 'House name',
            fillColor: c.surface,
          ),
          style: HouseText.body.copyWith(color: c.ink),
        ),
        const SizedBox(height: Space.xxl),
        const SectionHeader('Who lives there?'),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<HomeSize>(
            showSelectedIcon: false,
            style: _segmentStyle(c),
            segments: [
              for (final s in HomeSize.values)
                ButtonSegment(
                  value: s,
                  label: Text(s.label, maxLines: 1, softWrap: false),
                ),
            ],
            selected: {_size},
            onSelectionChanged: (s) => setState(() => _size = s.first),
          ),
        ),
        const SizedBox(height: Space.xl),
        const SectionHeader('What kind of home?'),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<HomeType>(
            showSelectedIcon: false,
            style: _segmentStyle(c),
            segments: [
              for (final t in HomeType.values)
                ButtonSegment(value: t, label: Text(t.label)),
            ],
            selected: {_type},
            onSelectionChanged: (s) => setState(() => _type = s.first),
          ),
        ),
        const SizedBox(height: Space.xxl),
        const SectionHeader('Starter chores'),
        GroupedList(
          children: [
            for (final s in chores)
              Semantics(
                checked: !_skipped.contains(s.title),
                child: ListRow(
                  title: s.title,
                  subtitle: '${repeatsLabel(s.repeat)} · ${s.points} points',
                  trailing: AnimatedSwitcher(
                    duration: Motion.fast,
                    child: _skipped.contains(s.title)
                        ? Icon(
                            Icons.circle_outlined,
                            key: const ValueKey('off'),
                            color: c.inkTertiary,
                          )
                        : Icon(
                            Icons.check_circle_rounded,
                            key: const ValueKey('on'),
                            color: c.accent,
                          ),
                  ),
                  onTap: () => setState(() {
                    if (!_skipped.remove(s.title)) _skipped.add(s.title);
                  }),
                ),
              ),
          ],
        ),
        const SizedBox(height: Space.s),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: Space.l),
          child: Text(
            _size == HomeSize.justMe
                ? 'They\'re all yours. Change any of them later.'
                : 'Anyone in the house can do these. Change who, when and '
                      'how often later.',
            style: HouseText.footnote.copyWith(color: c.inkSecondary),
          ),
        ),
      ],
    );
  }
}

/// Segments on the grey page background: white when not picked, and
/// tight padding so four fit on a small phone.
ButtonStyle _segmentStyle(HouseColors c) => ButtonStyle(
  backgroundColor: WidgetStateProperty.resolveWith(
    (s) => s.contains(WidgetState.selected) ? c.accent : c.surface,
  ),
  padding: const WidgetStatePropertyAll(
    EdgeInsets.symmetric(horizontal: Space.xs),
  ),
  minimumSize: const WidgetStatePropertyAll(Size(0, Sizes.minTouch)),
);

// Ready

class _ReadyStep extends StatelessWidget {
  const _ReadyStep({required this.house});

  final House house;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return _StepScaffold(
      title: '${house.houseName} is ready',
      subtitle:
          'Send this code to the people you live with. They choose Join a '
          'house and type it in.',
      footer: PillButton(
        label: 'Go to Today',
        expand: true,
        onPressed: () => context.go('/today'),
      ),
      children: [
        GroupedList(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: Space.xxl),
              child: Column(
                children: [
                  Text(
                    'HOUSE CODE',
                    style: HouseText.eyebrow.copyWith(color: c.inkSecondary),
                  ),
                  const SizedBox(height: Space.s),
                  SelectableText(
                    house.id,
                    style: HouseText.largeTitle.copyWith(
                      color: c.ink,
                      letterSpacing: 6,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: Space.l),
                  Wrap(
                    spacing: Space.s,
                    runSpacing: Space.s,
                    alignment: WrapAlignment.center,
                    children: [
                      Builder(
                        builder: (button) => PillButton(
                          label: 'Share',
                          icon: Icons.ios_share_rounded,
                          style: PillStyle.tinted,
                          onPressed: () => shareInvite(button, house),
                        ),
                      ),
                      PillButton(
                        label: 'Copy code',
                        icon: Icons.copy_rounded,
                        style: PillStyle.tinted,
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: house.id),
                          );
                          if (context.mounted) {
                            showUndoToast(context, 'Code copied');
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}
