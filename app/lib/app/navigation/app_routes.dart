import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../di/injection.dart';
import '../../features/claude_account/presentation/cubit/claude_sign_in_cubit.dart';
import '../../features/claude_account/presentation/widgets/claude_sign_in_sheet.dart';
import '../../features/connection/presentation/cubit/hub_status_cubit.dart';
import '../pages/settings_page.dart';

/// Screens opened on top of the home shell.
abstract final class AppRoutes {
  /// Signs the Mac's Claude in (again or with another account).
  static Future<void> openClaudeSignIn(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider(
        create: (_) => serviceLocator<ClaudeSignInCubit>()..loadAccount(),
        child: const ClaudeSignInSheet(),
      ),
    );
  }

  static Future<void> openSettings(BuildContext context) {
    context.read<HubStatusCubit>().check();
    return Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const SettingsPage()));
  }
}
