import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/l10n/l10n.dart';
import '../core/motion/motion_policy.dart';
import '../core/settings/app_settings.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/app_metrics.dart';
import '../core/theme/app_theme.dart';
import '../features/intro/intro_gate.dart';
import '../features/reminders/reminder_opener.dart';
import '../features/shell/app_shell.dart';
import '../features/streaks/streak_celebration.dart';
import '../features/timer_notification/timer_notification_opener.dart';
import '../ui/controls/undo_toast.dart';
import '../ui/depth/floating_surface.dart';
import '../ui/glass/glass.dart';
import '../ui/navigation/app_page_route.dart';
import 'app_scope.dart';
import 'app_scroll_behavior.dart';

/// The root widget.
///
/// It provides the [AppScope], follows the language setting (or the device
/// when none is chosen), applies the dark theme, resolves the motion policy,
/// gives sheets and toasts their glass, hosts the undo toast and shows the
/// [AppShell].
class DiscilineApp extends StatelessWidget {
  /// Creates the app over [services]. [home] replaces the shell, for tests
  /// that mount a single screen.
  const DiscilineApp({super.key, required this.services, this.home, this.showIntro = false});

  /// Whether to begin with the introduction of the first launch.
  final bool showIntro;

  /// The services every screen reads through [AppScope].
  final AppServices services;

  /// The first screen; the [AppShell] when `null`.
  final Widget? home;

  /// Keeps toasts clear of the bottom bar and its add button.
  static const double _toastInset =
      AppSizes.bottomBarFloat + GlassBottomBarShape.height + AppSpacing.sm;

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
            theme: AppTheme.dark(pageTransitions: AppPageTransitionsBuilder.theme),
            darkTheme: AppTheme.dark(pageTransitions: AppPageTransitionsBuilder.theme),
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
                child: ColoredBox(
                  color: AppColors.black,
                  // Above the navigator: every route finds them, and a toast
                  // outlives the screen that caused it.
                  child: FloatingSurfaceScope(
                    builder: glassFloatingSurface,
                    child: UndoToastHost(
                      bottomInset: _toastInset,
                      child: StreakCelebrationHost(child: child!),
                    ),
                  ),
                ),
              ),
            ),
            navigatorObservers: <NavigatorObserver>[
              if (services.glassQuality case final GlassQualityController glass)
                glass.navigatorObserver,
            ],
            home: IntroGate(
              show: showIntro,
              child: ReminderOpener(
                child: TimerNotificationOpener(child: home ?? const AppShell()),
              ),
            ),
          );
        },
      ),
    );
  }
}
