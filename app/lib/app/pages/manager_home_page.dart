import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/assistant/presentation/cubit/assistant_name_cubit.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_breakpoints.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/default_content_width.dart';
import '../../core/widgets/default_screen_header.dart';
import '../../core/widgets/default_square_icon_button.dart';
import '../../features/call/presentation/cubit/call_cubit.dart';
import '../../features/call/presentation/cubit/call_state.dart';
import '../../features/call/presentation/widgets/call_keyboard_shortcuts.dart';
import '../../features/call/presentation/widgets/call_lobby.dart';
import '../../features/projects/domain/entities/waiting_session.dart';
import '../../features/projects/presentation/cubit/projects_cubit.dart';
import '../../features/projects/presentation/cubit/projects_state.dart';
import '../../features/projects/presentation/widgets/laptop_status_line.dart';
import '../../features/projects/presentation/widgets/waiting_on_you_banner.dart';
import '../widgets/today_panel.dart';

/// Home: the manager's orb and what is waiting on the owner. On a phone the
/// header carries the laptop status; on the Mac the sidebar does, and a
/// "today" panel sits beside the orb.
class ManagerHomePage extends StatelessWidget {
  final AppLayoutClass layoutClass;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenWaiting;
  final ValueChanged<WaitingSession> onAskAboutWaitingSession;

  const ManagerHomePage({
    super.key,
    required this.layoutClass,
    required this.onOpenSettings,
    required this.onOpenWaiting,
    required this.onAskAboutWaitingSession,
  });

  @override
  Widget build(BuildContext context) {
    final callCubit = context.read<CallCubit>();
    final lobby = BlocBuilder<CallCubit, CallState>(
      buildWhen: (previous, current) => previous.failure != current.failure,
      builder: (context, callState) => CallLobby(
        lastCallFailure: callState.failure,
        onStartCall: callCubit.startCall,
        showsKeyboardHint: layoutClass == AppLayoutClass.desktop,
      ),
    );
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: BlocBuilder<ProjectsCubit, ProjectsState>(
          builder: (context, projectsState) {
            if (layoutClass.usesNavigationRail) {
              return CallKeyboardShortcuts(
                onPrimary: callCubit.startCall,
                child: Row(
                  children: [
                    Expanded(child: lobby),
                    if (layoutClass == AppLayoutClass.desktop)
                      TodayPanel(
                        projectsState: projectsState,
                        onAskAboutWaitingSession: onAskAboutWaitingSession,
                        onOpenProjects: onOpenWaiting,
                      ),
                  ],
                ),
              );
            }
            final waitingSessions = projectsState is ProjectsLoaded
                ? projectsState.waitingSessions
                : const <WaitingSession>[];
            return DefaultContentWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DefaultScreenHeader(
                    title: context.watch<AssistantNameCubit>().state,
                    subtitle: LaptopStatusLine(state: projectsState),
                    trailing: DefaultSquareIconButton(
                      icon: AppIcons.settings,
                      semanticLabel: AppStrings.openSettings,
                      onPressed: onOpenSettings,
                    ),
                  ),
                  Expanded(child: lobby),
                  if (waitingSessions.isNotEmpty)
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppSpacing.screenEdge,
                        0,
                        AppSpacing.screenEdge,
                        AppSpacing.large,
                      ),
                      child: WaitingOnYouBanner(
                        waitingSessions: waitingSessions,
                        onTap: onOpenWaiting,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
