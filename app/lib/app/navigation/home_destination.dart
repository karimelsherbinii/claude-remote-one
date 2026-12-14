import 'package:flutter/material.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_icons.dart';

/// The top-level sections, in navigation order.
enum HomeDestination {
  manager(
    label: AppStrings.managerTab,
    icon: AppIcons.managerTab,
    selectedIcon: AppIcons.managerTabSelected,
  ),
  projects(
    label: AppStrings.projectsTab,
    icon: AppIcons.projectsTab,
    selectedIcon: AppIcons.projectsTabSelected,
  ),
  chat(
    label: AppStrings.chatTab,
    icon: AppIcons.chatTab,
    selectedIcon: AppIcons.chatTabSelected,
  );

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  const HomeDestination({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });
}
