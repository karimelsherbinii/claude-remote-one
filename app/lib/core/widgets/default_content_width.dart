import 'package:flutter/widgets.dart';

import '../theme/app_sizes.dart';

/// Keeps content readable on tablets and the Mac: centered, capped width.
class DefaultContentWidth extends StatelessWidget {
  final Widget child;

  const DefaultContentWidth({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: AppSizes.maximumContentWidth),
        child: child,
      ),
    );
  }
}
