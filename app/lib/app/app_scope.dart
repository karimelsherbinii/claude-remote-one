import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../di/injection.dart';
import '../features/call/presentation/cubit/call_cubit.dart';
import '../features/assistant/presentation/cubit/assistant_name_cubit.dart';
import '../features/chat/presentation/cubit/chat_cubit.dart';
import '../features/chat/presentation/cubit/voice_note_player_cubit.dart';
import '../features/connection/presentation/cubit/connection_settings_cubit.dart';
import '../features/connection/presentation/cubit/hub_status_cubit.dart';
import '../features/projects/presentation/cubit/projects_browser_cubit.dart';
import '../features/projects/presentation/cubit/projects_cubit.dart';
import 'navigation/home_navigation_cubit.dart';

/// App-wide state. Sits above everything that rebuilds on window size, so
/// resizing the Mac window or rotating a tablet never drops a call, a chat
/// reply or the selected section.
class AppScope extends StatelessWidget {
  final Widget child;

  const AppScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => serviceLocator<HomeNavigationCubit>()),
        BlocProvider(create: (_) => serviceLocator<ProjectsCubit>()..start()),
        BlocProvider(create: (_) => serviceLocator<ProjectsBrowserCubit>()),
        BlocProvider.value(value: serviceLocator<ChatCubit>()..watchUpdates()),
        BlocProvider.value(
          value: serviceLocator<AssistantNameCubit>()..watch(),
        ),
        BlocProvider.value(value: serviceLocator<VoiceNotePlayerCubit>()),
        BlocProvider(create: (_) => serviceLocator<CallCubit>()),
        BlocProvider(
          create: (_) => serviceLocator<ConnectionSettingsCubit>()..load(),
        ),
        BlocProvider(create: (_) => serviceLocator<HubStatusCubit>()),
      ],
      child: child,
    );
  }
}
