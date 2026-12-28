# l10n

Generated output. Do not edit anything in this folder by hand.

- `app_en.arb`, `app_ar.arb`: written by `tool/merge_arb.dart` from the fragments.
- `app_localizations*.dart`: written by `flutter gen-l10n` (class `AppLocalizations`).

## Adding or changing strings

1. Edit a fragment beside the code that uses it: `lib/<area>/l10n/<name>_en.arb` and
   `<name>_ar.arb`, for example `lib/features/today/l10n/today_en.arb`. Any folder named `l10n`
   under `lib` is scanned. Keys are camelCase and start with the feature's name
   (`todayEmptyTitle`), so two features never collide.
2. Put descriptions and placeholders (`"@key": {...}`) in the English fragment only.
3. Run, from the project root:

   ```
   dart run tool/merge_arb.dart && flutter gen-l10n
   ```

4. Use the string: `context.l10n.todayEmptyTitle` (import `lib/core/l10n/l10n.dart`).

The merge fails, and writes nothing, when a key is defined twice, when a key is missing from
either language, or when an `@key` describes a key that does not exist.

Writing rules: Arabic is Modern Standard Arabic, simple and direct, short verbs on buttons, no
dialect, no exclamation marks. English is plain and grammatical. No string literals in widgets.
