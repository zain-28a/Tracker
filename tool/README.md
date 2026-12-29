# tool

Developer scripts, run from the project root with `dart run`.

- `merge_arb.dart`: merges the string fragments (`lib/**/l10n/*_en.arb`, `*_ar.arb`) into
  `lib/l10n/app_en.arb` and `app_ar.arb`. Fails, writing nothing, on a duplicate key, a key
  missing from either language, or an `@key` with no key. Follow it with `flutter gen-l10n`.
- `tracker_icons/`: the icons a tracker can have. `catalog.txt` is the list: key, drawing, group,
  names and search words in English and Arabic. `build.py` turns it into the two fonts
  (`assets/fonts/TrackerIcons-*.ttf`, only the drawings used: about 310 KB, 150 KB packed) and the
  Dart table `lib/features/trackers/icons/icon_catalog.g.dart`; run `dart format -l 100` on it
  afterwards. The drawings are Phosphor Icons 2.1.2 (filled and regular), MIT licence, see
  `assets/fonts/MIT-Phosphor.txt`. A new drawing needs Phosphor's `@phosphor-icons/web` package
  and `fonttools`; the top of the script says how.
