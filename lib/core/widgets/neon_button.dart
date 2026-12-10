import 'package:flutter/material.dart';
import 'pill_button.dart';

/// Legacy name kept for the sign-in screen until it is rebuilt (redesign
/// Phase 5). It is now a plain [PillButton].
class NeonButton extends StatelessWidget {
  final String text;
  final VoidCallback onPressed;
  final bool isLoading;

  const NeonButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return PillButton(
      label: text,
      onPressed: onPressed,
      busy: isLoading,
      expand: true,
    );
  }
}
