import 'package:flutter/material.dart';

import '../theme/app_sizes.dart';

/// A small colored dot with a soft glow of the same color.
class DefaultStatusDot extends StatelessWidget {
  final Color color;
  final double? diameter;

  const DefaultStatusDot({super.key, required this.color, this.diameter});

  @override
  Widget build(BuildContext context) {
    final size = diameter ?? AppSizes.statusDot;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.6), blurRadius: size),
        ],
      ),
    );
  }
}
