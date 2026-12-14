import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/assistant/presentation/cubit/assistant_name_cubit.dart';

import '../../features/call/presentation/pages/call_page.dart';
import '../../features/projects/presentation/cubit/projects_cubit.dart';
import '../../features/projects/presentation/cubit/projects_state.dart';
import '../navigation/home_destination.dart';
import '../navigation/home_navigation_cubit.dart';

/// The call, fed with the laptop's connection state. "Continue by typing"
/// ends the call and opens the chat.
class ActiveCallScreen extends StatelessWidget {
  /// On the Mac the call shows what was said in a side panel.
  final bool showsTranscript;

  const ActiveCallScreen({super.key, this.showsTranscript = false});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<ProjectsCubit, ProjectsState, bool>(
      selector: (state) => state is ProjectsLoaded,
      builder: (context, isLaptopConnected) => CallPage(
        assistantName: context.watch<AssistantNameCubit>().state,
        isLaptopConnected: isLaptopConnected,
        showsTranscript: showsTranscript,
        onContinueByTyping: () =>
            context.read<HomeNavigationCubit>().open(HomeDestination.chat),
      ),
    );
  }
}
