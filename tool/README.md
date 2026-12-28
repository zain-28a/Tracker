# tool

Developer scripts, run from the project root with `dart run`.

- `merge_arb.dart`: merges the string fragments (`lib/**/l10n/*_en.arb`, `*_ar.arb`) into
  `lib/l10n/app_en.arb` and `app_ar.arb`. Fails, writing nothing, on a duplicate key, a key
  missing from either language, or an `@key` with no key. Follow it with `flutter gen-l10n`.
