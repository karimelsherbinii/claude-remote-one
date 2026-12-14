import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/widgets/default_loading_view.dart';
import '../../../../core/widgets/default_section_label.dart';
import '../../../../core/widgets/default_surface_card.dart';
import '../cubit/connection_settings_cubit.dart';
import '../cubit/connection_settings_state.dart';
import '../cubit/hub_status_cubit.dart';
import '../cubit/hub_status_state.dart';
import 'connection_settings_form.dart';
import 'hub_status_line.dart';

/// "الاتصال باللاب": live status, then the connection form.
class ConnectionSettingsSection extends StatelessWidget {
  final VoidCallback onSaved;

  const ConnectionSettingsSection({super.key, required this.onSaved});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppSpacing.medium - AppSpacing.hairline,
      children: [
        const DefaultSectionLabel(text: AppStrings.connectionSection),
        DefaultSurfaceCard(
          child: BlocConsumer<ConnectionSettingsCubit, ConnectionSettingsState>(
            listenWhen: (previous, current) =>
                current.status == ConnectionSettingsStatus.saved &&
                previous.status != current.status,
            listener: (context, state) => onSaved(),
            builder: (context, state) {
              if (state.status == ConnectionSettingsStatus.loading) {
                return const DefaultLoadingView();
              }
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: AppSpacing.medium + AppSpacing.hairline,
                children: [
                  BlocBuilder<HubStatusCubit, HubStatusState>(
                    builder: (context, hubState) =>
                        HubStatusLine(state: hubState),
                  ),
                  ConnectionSettingsForm(
                    initialAddress: state.savedAddress,
                    hasSavedToken: state.hasSavedToken,
                    hasSavedCloudflareAccess: state.hasSavedCloudflareAccess,
                    isSaving: state.status == ConnectionSettingsStatus.saving,
                    errorMessage: state.failure?.message,
                    onSave: context.read<ConnectionSettingsCubit>().save,
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
