import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/assistant/presentation/cubit/assistant_name_cubit.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_breakpoints.dart';
import '../../features/call/presentation/cubit/call_cubit.dart';
import '../../features/call/presentation/cubit/call_state.dart';
import '../../features/chat/presentation/cubit/chat_cubit.dart';
import '../../features/chat/presentation/pages/chat_page.dart';
import '../../features/projects/presentation/pages/projects_page.dart';
import '../navigation/app_routes.dart';
import '../navigation/home_destination.dart';
import '../navigation/home_navigation_cubit.dart';
import '../pages/manager_home_page.dart';
import 'active_call_screen.dart';

/// All sections kept alive side by side; only the selected one is visible.
/// Cross-section actions (ask about a project, open settings) are wired here.
class HomeSections extends StatelessWidget {
  final HomeDestination selected;
  final AppLayoutClass layoutClass;

  const HomeSections({
    super.key,
    required this.selected,
    required this.layoutClass,
  });

  @override
  Widget build(BuildContext context) {
    final navigation = context.read<HomeNavigationCubit>();
    final showsPanels = layoutClass == AppLayoutClass.desktop;
    return IndexedStack(
      index: selected.index,
      children: [
        BlocSelector<CallCubit, CallState, bool>(
          selector: (state) => state.isCallActive,
          builder: (context, isCallActive) => isCallActive
              ? ActiveCallScreen(showsTranscript: showsPanels)
              : ManagerHomePage(
                  layoutClass: layoutClass,
                  onOpenSettings: () => AppRoutes.openSettings(context),
                  onOpenWaiting: () =>
                      navigation.open(HomeDestination.projects),
                  onAskAboutWaitingSession: (waiting) => _askManager(
                    context,
                    AppStrings.askAboutWaitingSessionPrompt(
                      waiting.project.name,
                    ),
                  ),
                ),
        ),
        ProjectsPage(
          showsDetailPanel: showsPanels,
          onAskAboutProject: (project) => _askManager(
            context,
            AppStrings.askAboutProjectPrompt(project.name),
          ),
          onAskAboutWaitingSession: (waiting) => _askManager(
            context,
            AppStrings.askAboutWaitingSessionPrompt(waiting.project.name),
          ),
          onOpenConnectionSettings: () => AppRoutes.openSettings(context),
        ),
        ChatPage(
          assistantName: context.watch<AssistantNameCubit>().state,
          showsWideLayout: layoutClass.usesNavigationRail,
          onStartCall: () {
            context.read<CallCubit>().startCall();
            navigation.open(HomeDestination.manager);
          },
          onSignInToClaude: () => AppRoutes.openClaudeSignIn(context),
        ),
      ],
    );
  }

  void _askManager(BuildContext context, String question) {
    context.read<ChatCubit>().send(question);
    context.read<HomeNavigationCubit>().open(HomeDestination.chat);
  }
}
