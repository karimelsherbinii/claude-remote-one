import 'package:flutter/material.dart';

import '../theme/app_sizes.dart';

/// Small teal ring that spins while the manager is working.
class DefaultActivitySpinner extends StatelessWidget {
  final double? diameter;

  const DefaultActivitySpinner({super.key, this.diameter});

  @override
  Widget build(BuildContext context) {
    final size = diameter ?? AppSizes.iconSmall;
    return SizedBox.square(
      dimension: size,
      child: CircularProgressIndicator(strokeWidth: size * 0.11),
    );
  }
}
