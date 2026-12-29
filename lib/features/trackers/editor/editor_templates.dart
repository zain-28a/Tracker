import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../domain/ids.dart';
import '../../../domain/models/models.dart';
import 'editor_draft.dart';

/// The optional examples offered while creating a tracker.
///
/// Choosing one only fills in the form. Everything in it can be changed, and
/// nothing is created until the user saves.
enum EditorTemplate {
  /// A nightly time range between 7 and 9 hours, with a quality rating.
  sleep,

  /// At least two hours a day, in as many sessions as it takes.
  study,

  /// At least eight cups a day.
  water,

  /// At least 100 grams a day.
  protein,

  /// At most two hours a day: the inverse goal.
  phone;

  /// The example's name, which is also the name it gives the tracker.
  String name(AppLocalizations l10n) => switch (this) {
    sleep => l10n.editorTemplateSleep,
    study => l10n.editorTemplateStudy,
    water => l10n.editorTemplateWater,
    protein => l10n.editorTemplateProtein,
    phone => l10n.editorTemplatePhone,
  };

  /// The palette colour it starts with.
  int get color => AppColors
      .trackerPalette[switch (this) {
        sleep => 5,
        study => 0,
        water => 3,
        protein => 2,
        phone => 4,
      }]
      .toARGB32();

  /// Fills [blank] with the example. The names are written in the language
  /// of [l10n] and are the user's own from then on.
  EditorDraft fill(EditorDraft blank, AppLocalizations l10n, IdGenerator ids) {
    final id = ids.newId();
    final fields = switch (this) {
      sleep => <FieldDefinition>[
        FieldDefinition.timeRange(id: id, name: l10n.editorTemplateFieldAsleep),
        FieldDefinition.rating(id: ids.newId(), name: l10n.editorTemplateFieldQuality),
      ],
      study => <FieldDefinition>[
        FieldDefinition.duration(id: id, name: l10n.editorTemplateFieldTime),
        FieldDefinition.text(id: ids.newId(), name: l10n.editorTemplateFieldTopic),
      ],
      water => <FieldDefinition>[
        FieldDefinition.number(
          id: id,
          name: l10n.editorTemplateFieldAmount,
          unit: l10n.editorTemplateUnitCups,
        ),
      ],
      protein => <FieldDefinition>[
        FieldDefinition.number(
          id: id,
          name: l10n.editorTemplateFieldAmount,
          unit: l10n.editorTemplateUnitGrams,
        ),
      ],
      phone => <FieldDefinition>[
        FieldDefinition.duration(id: id, name: l10n.editorTemplateFieldTime),
      ],
    };
    final goal = switch (this) {
      sleep => const GoalDraft(type: GoalType.between, lower: 7 * 3600, upper: 9 * 3600),
      study => const GoalDraft(type: GoalType.atLeast, lower: 2 * 3600),
      water => const GoalDraft(type: GoalType.atLeast, lower: 8),
      protein => const GoalDraft(type: GoalType.atLeast, lower: 100),
      phone => const GoalDraft(type: GoalType.atMost, upper: 2 * 3600),
    };
    final once = this == sleep || this == phone;
    return blank.copyWith(
      tracker: blank.tracker.copyWith(
        name: name(l10n),
        icon: icon,
        color: color,
        fields: fields,
        primaryFieldId: id,
        entryMode: once ? EntryMode.once : EntryMode.many,
        // Sleep stays off the line of the day (owner decision 25).
        showOnTimeline: this == study,
      ),
      goals: <String, GoalDraft>{id: goal},
    );
  }

  /// Its key in the icon set.
  String get icon => switch (this) {
    sleep => 'sleep',
    study => 'study',
    water => 'water',
    protein => 'protein',
    phone => 'phone',
  };
}
