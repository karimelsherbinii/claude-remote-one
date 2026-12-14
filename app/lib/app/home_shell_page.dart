import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/theme/app_breakpoints.dart';
import '../core/theme/app_sizes.dart';
import '../features/call/presentation/cubit/call_cubit.dart';
import '../features/call/presentation/cubit/call_state.dart';
import 'navigation/app_routes.dart';
import 'navigation/home_destination.dart';
import 'navigation/home_navigation_cubit.dart';
import 'widgets/active_call_screen.dart';
import 'widgets/home_navigation_bar.dart';
import 'widgets/home_sections.dart';
import 'widgets/home_sidebar.dart';

/// Lays out navigation for the screen size. On a phone the call takes the
/// whole screen; on the Mac and tablets it stays inside the manager section
/// next to the sidebar. App-wide state lives in AppScope.
class HomeShellPage extends StatelessWidget {
  const HomeShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    final layoutClass = AppLayoutClass.fromWidth(
      MediaQuery.sizeOf(context).width,
    );
    return BlocSelector<CallCubit, CallState, bool>(
      selector: (state) => state.isCallActive,
      builder: (context, isCallActive) {
        if (isCallActive && !layoutClass.usesNavigationRail) {
          return const ActiveCallScreen();
        }
        return BlocBuilder<HomeNavigationCubit, HomeDestination>(
          builder: (context, selected) {
            final onSelect = context.read<HomeNavigationCubit>().open;
            final sections = HomeSections(
              selected: selected,
              layoutClass: layoutClass,
            );
            if (!layoutClass.usesNavigationRail) {
              return Scaffold(
                body: sections,
                bottomNavigationBar: HomeNavigationBar(
                  selected: selected,
                  onSelect: onSelect,
                ),
              );
            }
            return Scaffold(
              body: Row(
                children: [
                  HomeSidebar(
                    width: layoutClass == AppLayoutClass.desktop
                        ? AppSizes.sidebarWidth
                        : AppSizes.compactSidebarWidth,
                    selected: selected,
                    onSelect: onSelect,
                    onOpenSettings: () => AppRoutes.openSettings(context),
                  ),
                  Expanded(child: sections),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
