import 'package:flutter/widgets.dart';

import '../../../../../core/l10n/l10n.dart';
import '../../../../../core/theme/app_metrics.dart';
import '../../../icons/icon_entry.dart';
import '../../../icons/icon_search.dart';
import '../../../icons/tracker_mark.dart';
import '../../widgets/reveal.dart';
import 'mark_cell.dart';
import 'mark_grid.dart';

/// Icons that fit the name being typed, one tap away under the name field.
///
/// They are offered only while the tracker still has the icon every new one
/// starts with, or one of these: a choice made elsewhere is left alone.
class IconSuggestions extends StatelessWidget {
  /// Creates the row.
  const IconSuggestions({
    super.key,
    required this.name,
    required this.iconKey,
    required this.color,
    required this.onChosen,
  });

  /// The tracker's name so far.
  final String name;

  /// The tracker's icon now.
  final String iconKey;

  /// The tracker's colour.
  final Color color;

  /// Chooses an icon.
  final ValueChanged<String> onChosen;

  @override
  Widget build(BuildContext context) {
    final language = Localizations.localeOf(context).languageCode;
    final icons = IconSearch.suggest(name, limit: 5);
    final offered =
        icons.isNotEmpty &&
        (iconKey == TrackerMark.fallbackKey || icons.any((icon) => icon.key == iconKey));
    return Reveal(
      child: !offered
          ? null
          : Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Row(
                children: <Widget>[
                  for (final IconEntry icon in icons)
                    SizedBox.square(
                      dimension: MarkGrid.rowHeight,
                      child: MarkCell(
                        key: ValueKey<String>('suggestion-${icon.key}'),
                        mark: IconMark(icon),
                        label: context.l10n.editorIconSuggestion(icon.name(language)),
                        color: color,
                        selected: icon.key == iconKey,
                        onPressed: () => onChosen(icon.key),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}
