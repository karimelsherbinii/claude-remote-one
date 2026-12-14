import 'package:flutter/material.dart';

import '../../../../core/constants/app_strings.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../domain/usecases/save_hub_connection.dart';
import 'connection_settings_field.dart';

/// Address, token and Cloudflare Access fields with a save button.
/// Holds only its text controllers; saving goes through [onSave].
/// Secret fields left empty keep what is already saved.
class ConnectionSettingsForm extends StatefulWidget {
  final String initialAddress;
  final bool hasSavedToken;
  final bool hasSavedCloudflareAccess;
  final bool isSaving;
  final String? errorMessage;
  final ValueChanged<SaveHubConnectionParams> onSave;

  const ConnectionSettingsForm({
    super.key,
    required this.initialAddress,
    required this.hasSavedToken,
    required this.hasSavedCloudflareAccess,
    required this.isSaving,
    required this.errorMessage,
    required this.onSave,
  });

  @override
  State<ConnectionSettingsForm> createState() => _ConnectionSettingsFormState();
}

class _ConnectionSettingsFormState extends State<ConnectionSettingsForm> {
  late final TextEditingController _addressController = TextEditingController(
    text: widget.initialAddress,
  );
  final TextEditingController _tokenController = TextEditingController();
  final TextEditingController _accessClientIdController =
      TextEditingController();
  final TextEditingController _accessClientSecretController =
      TextEditingController();

  @override
  void dispose() {
    _addressController.dispose();
    _tokenController.dispose();
    _accessClientIdController.dispose();
    _accessClientSecretController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final errorMessage = widget.errorMessage;
    return AutofillGroup(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.medium + AppSpacing.hairline,
        children: [
          ConnectionSettingsField(
            label: AppStrings.hubAddressLabel,
            controller: _addressController,
            hintText: AppStrings.hubAddressHint,
            keyboardType: TextInputType.url,
          ),
          ConnectionSettingsField(
            label: AppStrings.hubTokenLabel,
            controller: _tokenController,
            hintText: widget.hasSavedToken
                ? AppStrings.savedSecretPlaceholder
                : null,
            obscureText: true,
          ),
          ConnectionSettingsField(
            label: AppStrings.cloudflareAccessClientIdLabel,
            controller: _accessClientIdController,
            hintText: widget.hasSavedCloudflareAccess
                ? AppStrings.savedSecretPlaceholder
                : null,
          ),
          ConnectionSettingsField(
            label: AppStrings.cloudflareAccessClientSecretLabel,
            controller: _accessClientSecretController,
            hintText: widget.hasSavedCloudflareAccess
                ? AppStrings.savedSecretPlaceholder
                : null,
            obscureText: true,
          ),
          if (errorMessage != null)
            Text(
              errorMessage,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: AppColors.danger),
            ),
          FilledButton(
            onPressed: widget.isSaving
                ? null
                : () => widget.onSave(
                    SaveHubConnectionParams(
                      address: _addressController.text,
                      token: _tokenController.text,
                      accessClientId: _accessClientIdController.text,
                      accessClientSecret: _accessClientSecretController.text,
                    ),
                  ),
            child: const Text(AppStrings.save),
          ),
        ],
      ),
    );
  }
}
