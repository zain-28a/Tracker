import 'package:flutter/widgets.dart';

import '../../app/app_scope.dart';
import '../../core/direction.dart';
import '../../core/l10n/l10n.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_metrics.dart';
import '../../ui/controls/controls.dart';
import '../account/account_section.dart';
import '../health/health_section.dart';
import '../screen_time/screen_time_section.dart';
import '../shell/shell_metrics.dart';
import 'app_version.dart';
import 'backup/backup_files.dart';
import 'sections/data_section.dart';
import 'sections/feel_section.dart';
import 'sections/general_section.dart';
import 'sections/glass_section.dart';

/// The Settings tab: the account in a build that has one, language, day start hour, feedback, glass, motion,
/// export, import, what was deleted lately and the version.
///
/// It leaves room above and below its content for the glass bars. On a wide
/// window the groups stand in two columns.
class SettingsScreen extends StatefulWidget {
  /// Creates the screen. [files] replaces the system's file dialogs in tests.
  const SettingsScreen({super.key, this.files = const SystemBackupFiles()});

  /// How backup files are saved and opened.
  final BackupFiles files;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  /// Keeps a running export alive when a resize moves its group from one
  /// column to the other.
  final GlobalKey _dataKey = GlobalKey();

  static const double _twoColumns = 840;
  static const double _maxColumn = 560;

  @override
  Widget build(BuildContext context) {
    final data = DataSection(key: _dataKey, files: widget.files);
    final cloud = AppScope.of(context).cloud;
    final account = cloud == null ? null : AccountSection(account: cloud);
    final about = GroupedList(
      header: context.l10n.settingsSectionAbout,
      children: <Widget>[
        GroupedRow(
          title: context.l10n.appName,
          subtitle: context.l10n.settingsVersion,
          value: AppFormat.ltr(kAppVersion),
        ),
      ],
    );
    // Only where there is a health store to read.
    final health = AppScope.of(context).health.isSupported;
    final screenTime = AppScope.of(context).screenTimeSource.isSupported;
    return ColoredBox(
      color: AppColors.black,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final padding = ShellMetrics.scrollPadding(context, constraints.maxWidth);
          final wide = constraints.maxWidth - padding.horizontal >= _twoColumns;
          return SingleChildScrollView(
            padding: padding,
            child: wide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: _column(<Widget>[
                          const GeneralSection(),
                          const FeelSection(),
                          const GlassSection(),
                          const BarIndicatorSection(),
                          if (health) const HealthSection(),
                          if (screenTime) const ScreenTimeSection(),
                          if (screenTime) const ScreenTimeSection(),
                        ]),
                      ),
                      const SizedBox(width: AppSpacing.xl),
                      Expanded(child: _column(<Widget>[?account, data, about])),
                    ],
                  )
                : Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: _maxColumn),
                      child: _column(<Widget>[
                        ?account,
                        const GeneralSection(),
                        const FeelSection(),
                        const GlassSection(),
                        const BarIndicatorSection(),
                        if (health) const HealthSection(),
                        data,
                        about,
                      ]),
                    ),
                  ),
          );
        },
      ),
    );
  }

  Widget _column(List<Widget> groups) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    mainAxisSize: MainAxisSize.min,
    children: <Widget>[
      for (final (i, group) in groups.indexed) ...<Widget>[
        if (i > 0) const SizedBox(height: AppSpacing.xl),
        group,
      ],
    ],
  );
}
