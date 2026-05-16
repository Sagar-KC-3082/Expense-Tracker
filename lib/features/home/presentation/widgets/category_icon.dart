import 'package:flutter/material.dart';

class CategoryIcon extends StatelessWidget {
  final Color color;
  final IconData icon;
  final double size;

  const CategoryIcon({
    super.key,
    required this.color,
    required this.icon,
    this.size = 24.0,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size + 20,
      height: size + 20,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Icon(
          icon,
          color: color,
          size: size,
        ),
      ),
    );
  }
}
