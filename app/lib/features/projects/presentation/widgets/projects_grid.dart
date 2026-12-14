import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_sizes.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/entities/project.dart';
import 'project_card.dart';

/// Mac: projects as a grid of equal tiles; the selected one is outlined.
class ProjectsGrid extends StatelessWidget {
  final List<Project> projects;
  final Project? selectedProject;
  final ValueChanged<Project> onSelect;

  const ProjectsGrid({
    super.key,
    required this.projects,
    required this.selectedProject,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    if (projects.isEmpty) {
      return Center(
        child: Text(
          AppStrings.noMatchingProjects,
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
        ),
      );
    }
    final gap = AppSpacing.medium;
    return GridView.builder(
      padding: EdgeInsets.only(bottom: AppSpacing.screenEdge),
      gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: AppSizes.projectTileMinimumWidth * 1.4,
        mainAxisExtent: AppSizes.projectTileHeight,
        crossAxisSpacing: gap,
        mainAxisSpacing: gap,
      ),
      itemCount: projects.length,
      itemBuilder: (context, index) {
        final project = projects[index];
        return ProjectCard(
          project: project,
          isSelected: project.name == selectedProject?.name,
          onTap: () => onSelect(project),
        );
      },
    );
  }
}
