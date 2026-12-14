import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/assistant/presentation/cubit/assistant_name_cubit.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_sizes.dart';
import '../../core/theme/app_spacing.dart';
import '../../features/call/domain/entities/call_phase.dart';
import '../../features/call/presentation/cubit/call_cubit.dart';
import '../../features/call/presentation/cubit/call_state.dart';
import '../../features/call/presentation/widgets/call_duration_text.dart';
import '../../features/call/presentation/widgets/voice_orb.dart';
import '../../features/projects/presentation/cubit/projects_cubit.dart';
import '../../features/projects/presentation/cubit/projects_state.dart';
import '../../features/projects/presentation/widgets/laptop_status_line.dart';
import '../navigation/home_destination.dart';
import 'home_sidebar_badge.dart';
import 'home_sidebar_item.dart';

/// Mac and tablet navigation on the start edge (right in Arabic): the
/// manager's name and laptop status, the sections, and settings at the bottom.
class HomeSidebar extends StatelessWidget {
  final double width;
  final HomeDestination selected;
  final ValueChanged<HomeDestination> onSelect;
  final VoidCallback onOpenSettings;

  const HomeSidebar({
    super.key,
    required this.width,
    required this.selected,
    required this.onSelect,
    required this.onOpenSettings,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      width: width,
      decoration: const BoxDecoration(
        color: AppColors.navigationBackground,
        border: BorderDirectional(
          end: BorderSide(color: AppColors.divider, width: AppSizes.hairline),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppSpacing.large,
        AppSpacing.section - AppSpacing.extraSmall,
        AppSpacing.large,
        AppSpacing.screenEdge,
      ),
      child: BlocBuilder<ProjectsCubit, ProjectsState>(
        builder: (context, projectsState) {
          final waitingCount = projectsState is ProjectsLoaded
              ? projectsState.waitingSessions.length
              : 0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(horizontal: AppSpacing.small),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: AppSpacing.small,
                  children: [
                    Row(
                      spacing: AppSpacing.small,
                      children: [
                        ExcludeSemantics(
                          child: VoiceOrb(
                            phase: CallPhase.listening,
                            soundLevel: 0,
                            semanticLabel: AppStrings.appTitle,
                            onTap: null,
                            diameter: AppSizes.sidebarOrb,
                          ),
                        ),
                        Text(
                          context.watch<AssistantNameCubit>().state,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    LaptopStatusLine(state: projectsState),
                  ],
                ),
              ),
              SizedBox(height: AppSpacing.section - AppSpacing.extraSmall),
              BlocSelector<CallCubit, CallState, DateTime?>(
                selector: (state) => state.startedAt,
                builder: (context, callStartedAt) => Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.extraSmall,
                  children: [
                    for (final destination in HomeDestination.values)
                      HomeSidebarItem(
                        icon: destination == selected
                            ? destination.selectedIcon
                            : destination.icon,
                        label: destination.label,
                        isSelected: destination == selected,
                        onTap: () => onSelect(destination),
                        trailing: switch (destination) {
                          HomeDestination.manager when callStartedAt != null =>
                            CallDurationText(startedAt: callStartedAt),
                          HomeDestination.projects when waitingCount > 0 =>
                            HomeSidebarBadge(count: waitingCount),
                          _ => null,
                        },
                      ),
                  ],
                ),
              ),
              const Spacer(),
              HomeSidebarItem(
                icon: AppIcons.settings,
                label: AppStrings.settingsTitle,
                isSelected: false,
                onTap: onOpenSettings,
              ),
            ],
          );
        },
      ),
    );
  }
}
