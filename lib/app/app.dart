import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/l10n.dart';
import '../core/motion/motion_policy.dart';
import '../core/settings/app_settings.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_theme.dart';
import '../features/shell/app_shell.dart';
import 'app_scope.dart';
import 'app_scroll_behavior.dart';

/// The root widget.
///
/// It provides the [AppScope], follows the language setting (or the device
/// when none is chosen), applies the dark theme, resolves the motion policy
/// and shows the [AppShell].
class DiscilineApp extends StatelessWidget {
  /// Creates the app over [services]. [home] replaces the shell, for tests
  /// that mount a single screen.
  const DiscilineApp({super.key, required this.services, this.home});

  /// The services every screen reads through [AppScope].
  final AppServices services;

  /// The first screen; the [AppShell] when `null`.
  final Widget? home;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: Builder(
        builder: (context) {
          final settings = AppScope.settingsOf(context);
          final language = settings.languageCode;
          return MaterialApp(
            debugShowCheckedModeBanner: false,
            onGenerateTitle: (context) => context.l10n.appName,
            color: AppColors.black,
            theme: AppTheme.dark(),
            darkTheme: AppTheme.dark(),
            themeMode: ThemeMode.dark,
            locale: language == null ? null : Locale(language),
            // English first: it is the fallback for a device language the
            // app does not ship.
            supportedLocales: <Locale>[
              for (final code in AppSettings.supportedLanguageCodes) Locale(code),
            ],
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            scrollBehavior: const AppScrollBehavior(),
            builder: (context, child) => MotionPolicyResolver(
              preference: settings.motion,
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: AppTheme.overlayStyle,
                child: ColoredBox(color: AppColors.black, child: child),
              ),
            ),
            home: home ?? const AppShell(),
          );
        },
      ),
    );
  }
}
