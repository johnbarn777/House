import 'package:flutter/material.dart';
import '../theme/house_tokens.dart';

/// Round initial avatar with a stable color per member.
class HouseAvatar extends StatelessWidget {
  const HouseAvatar({
    required this.id,
    required this.name,
    this.size = 40,
    this.photoUrl,
    super.key,
  });

  final String id;
  final String name;
  final double size;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final initial = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    final color = HouseColors.avatarFor(id);
    return ExcludeSemantics(
      child: CircleAvatar(
        radius: size / 2,
        backgroundColor: color,
        foregroundImage: photoUrl != null ? NetworkImage(photoUrl!) : null,
        child: Text(
          initial,
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.4,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
