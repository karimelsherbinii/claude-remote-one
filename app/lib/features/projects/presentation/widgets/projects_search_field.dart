import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_sizes.dart';

/// "دوّر على مشروع" box at the top of the Mac projects screen.
class ProjectsSearchField extends StatelessWidget {
  final ValueChanged<String> onChanged;

  const ProjectsSearchField({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: AppSizes.searchFieldWidth,
      height: AppSizes.searchFieldHeight,
      child: TextField(
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        style: Theme.of(context).textTheme.bodyMedium,
        decoration: InputDecoration(
          hintText: AppStrings.searchProjects,
          fillColor: AppColors.surface,
          prefixIcon: Icon(
            AppIcons.search,
            size: AppSizes.iconSmall,
            color: AppColors.textFaint,
          ),
        ),
      ),
    );
  }
}
