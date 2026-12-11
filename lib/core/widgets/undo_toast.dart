import '../theme/app_theme.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../theme/house_text.dart';
import '../theme/house_tokens.dart';

OverlayEntry? _current;

/// Shows a dark capsule above the tab bar for [Motion.toastVisible], with an
/// Undo button when [onUndo] is given. A new toast replaces the old one.
void showUndoToast(
  BuildContext context,
  String message, {
  VoidCallback? onUndo,
}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  _current?.remove();
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => _UndoToast(
      message: message,
      onUndo: onUndo,
      onGone: () {
        if (_current == entry) _current = null;
        if (entry.mounted) entry.remove();
      },
    ),
  );
  _current = entry;
  overlay.insert(entry);
}

class _UndoToast extends StatefulWidget {
  const _UndoToast({required this.message, required this.onGone, this.onUndo});

  final String message;
  final VoidCallback? onUndo;
  final VoidCallback onGone;

  @override
  State<_UndoToast> createState() => _UndoToastState();
}

class _UndoToastState extends State<_UndoToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: Motion.sheet,
    reverseDuration: Motion.standard,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: Motion.curve,
  );
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _controller.forward();
    _timer = Timer(Motion.toastVisible, _dismiss);
  }

  Future<void> _dismiss() async {
    _timer?.cancel();
    if (!mounted) return;
    await _controller.reverse();
    widget.onGone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom + 96;
    return Positioned(
      left: 24,
      right: 24,
      bottom: bottom,
      child: FadeTransition(
        opacity: _curve,
        child: SlideTransition(
          position: Tween(
            begin: const Offset(0, 0.4),
            end: Offset.zero,
          ).animate(_curve),
          child: Semantics(
            liveRegion: true,
            child: Material(
              color: AppTheme.toastColor(Theme.of(context).brightness),
              shape: const StadiumBorder(),
              elevation: 6,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 52),
                child: Padding(
                  padding: const EdgeInsets.only(
                    left: Space.xl,
                    right: Space.s,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.message,
                          style: HouseText.subhead.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      if (widget.onUndo != null)
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFF7FD3D9),
                          ),
                          onPressed: () {
                            widget.onUndo!();
                            _dismiss();
                          },
                          child: const Text('Undo'),
                        )
                      else
                        const SizedBox(height: 44),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
