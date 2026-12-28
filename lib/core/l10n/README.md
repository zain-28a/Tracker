# core/l10n

- `core_en.arb`, `core_ar.arb`: the strings shared by the whole app (app name, tab labels, common
  actions, time markers, short units). A fragment pair like any other.
- `l10n.dart`: `context.l10n`, shorthand for `AppLocalizations.of(context)`. Import this file
  instead of the generated one.

How to add strings: see `lib/l10n/README.md`.
