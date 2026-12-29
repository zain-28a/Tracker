# features/trackers

- `trackers_screen.dart`: `TrackersScreen`, the Trackers tab.
- `library/`: its lists, rows, dragging and actions.
- `categories/`: the sheets that manage categories.
- `tracker_editor_screen.dart`: `TrackerEditorScreen({trackerId})`, create or edit a tracker.
- `editor/`: the parts of the editor.
- `l10n/`: the strings of the library (`trackers…`).
- `icons/`: what a tracker shows as its sign. `tracker_mark.dart` reads the stored key
  (`Tracker.icon`: an icon, its outline, an emoji or letters), `tracker_glyph.dart` draws it,
  `icon_search.dart` finds icons by Arabic or English words. `icon_catalog.g.dart` is written by
  `tool/tracker_icons/build.py`.
- `tracker_badge.dart`: `TrackerBadge.of(tracker)`, the icon in the tracker's colour on a disc.
