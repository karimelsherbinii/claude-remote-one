import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../core/constants/app_strings.dart';
import '../core/theme/app_breakpoints.dart';
import '../core/theme/app_theme.dart';
import 'app_scope.dart';
import 'home_shell_page.dart';

class CommandCenterApp extends StatelessWidget {
  const CommandCenterApp({super.key});

  @override
  Widget build(BuildContext context) {
    // Phones scale from the phone frame; wider screens keep real sizes and
    // gain the sidebar and panels instead of stretching a phone layout.
    final screenSize = MediaQuery.sizeOf(context);
    final layoutClass = AppLayoutClass.fromWidth(screenSize.width);
    return AppScope(
      child: ScreenUtilInit(
        key: ValueKey(layoutClass),
        designSize: layoutClass.designSizeFor(screenSize),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, _) => MaterialApp(
          title: AppStrings.appTitle,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.dark(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const HomeShellPage(),
        ),
      ),
    );
  }
}
