import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/constants/app_strings.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/default_content_width.dart';
import '../../core/widgets/default_screen_header.dart';
import '../../di/injection.dart';
import '../../features/call/presentation/widgets/voice_settings_section.dart';
import '../../features/claude_account/presentation/cubit/claude_sign_in_cubit.dart';
import '../../features/claude_account/presentation/widgets/claude_account_section.dart';
import '../../features/connection/presentation/cubit/hub_status_cubit.dart';
import '../../features/connection/presentation/cubit/hub_status_state.dart';
import '../../features/connection/presentation/widgets/connection_settings_section.dart';
import '../../features/projects/presentation/cubit/projects_cubit.dart';
import '../navigation/app_routes.dart';
import '../widgets/safety_notice_section.dart';
import '../../core/theme/app_icons.dart';

/// Connection to the laptop, voice, and what the manager is allowed to do.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: DefaultContentWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DefaultScreenHeader(
                title: AppStrings.settingsTitle,
                leading: IconButton(
                  tooltip: AppStrings.back,
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(AppIcons.back),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppSpacing.screenEdge,
                    AppSpacing.small,
                    AppSpacing.screenEdge,
                    AppSpacing.section,
                  ),
                  children: [
                    ConnectionSettingsSection(
                      onSaved: () => _onConnectionSaved(context),
                    ),
                    SizedBox(height: AppSpacing.extraLarge),
                    BlocProvider(
                      create: (_) =>
                          serviceLocator<ClaudeSignInCubit>()..loadAccount(),
                      child: Builder(
                        builder: (context) => ClaudeAccountSection(
                          onSwitchAccount: () async {
                            await AppRoutes.openClaudeSignIn(context);
                            if (context.mounted) {
                              await context
                                  .read<ClaudeSignInCubit>()
                                  .loadAccount();
                            }
                          },
                        ),
                      ),
                    ),
                    SizedBox(height: AppSpacing.extraLarge),
                    BlocBuilder<HubStatusCubit, HubStatusState>(
                      builder: (context, state) => VoiceSettingsSection(
                        speechVoice: state is HubStatusReachable
                            ? state.status.speechVoice
                            : null,
                      ),
                    ),
                    SizedBox(height: AppSpacing.extraLarge),
                    const SafetyNoticeSection(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onConnectionSaved(BuildContext context) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text(AppStrings.saved)));
    context.read<HubStatusCubit>().check();
    context.read<ProjectsCubit>().refresh();
  }
}
