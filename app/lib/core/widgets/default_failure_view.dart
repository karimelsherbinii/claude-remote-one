import 'package:flutter/material.dart';

import '../constants/app_strings.dart';
import '../error/failures.dart';
import 'default_message_view.dart';
import '../../core/theme/app_icons.dart';

/// Shows a [Failure] in words the owner can act on, with a retry.
class DefaultFailureView extends StatelessWidget {
  final Failure failure;
  final VoidCallback onRetry;
  final VoidCallback onOpenConnectionSettings;

  const DefaultFailureView({
    super.key,
    required this.failure,
    required this.onRetry,
    required this.onOpenConnectionSettings,
  });

  @override
  Widget build(BuildContext context) {
    return switch (failure) {
      NotConfiguredFailure() || UnauthorizedFailure() => DefaultMessageView(
        icon: AppIcons.accessKey,
        title: failure is NotConfiguredFailure
            ? AppStrings.notConfiguredTitle
            : AppStrings.unauthorizedTitle,
        message: AppStrings.connectionSettingsHint,
        actionLabel: AppStrings.openConnectionSettings,
        onAction: onOpenConnectionSettings,
      ),
      NetworkFailure() => DefaultMessageView(
        icon: AppIcons.unreachable,
        title: AppStrings.hubUnreachableTitle,
        message: AppStrings.hubUnreachableMessage,
        actionLabel: AppStrings.retry,
        onAction: onRetry,
      ),
      _ => DefaultMessageView(
        icon: AppIcons.genericError,
        title: AppStrings.genericErrorTitle,
        message: failure.message,
        actionLabel: AppStrings.retry,
        onAction: onRetry,
      ),
    };
  }
}
