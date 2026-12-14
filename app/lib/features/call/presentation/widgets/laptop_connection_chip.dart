import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/default_pill_chip.dart';
import '../../../../core/theme/app_icons.dart';

class LaptopConnectionChip extends StatelessWidget {
  final bool isConnected;

  const LaptopConnectionChip({super.key, required this.isConnected});

  @override
  Widget build(BuildContext context) {
    return DefaultPillChip(
      icon: AppIcons.laptop,
      iconColor: isConnected ? AppColors.accent : AppColors.attention,
      label: isConnected
          ? AppStrings.laptopConnected
          : AppStrings.hubUnreachableTitle,
    );
  }
}
