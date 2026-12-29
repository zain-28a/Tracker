# ui/sheets

The one sheet system. Import `app_sheet.dart`; the other files are its parts.

- `app_sheet.dart`: `showAppSheet`, `SheetDetent`, `AppSheetController`.
- `sheet_route.dart`: the route: back button, Escape, barrier, one sheet at a time.
- `sheet_view.dart`: the movement: springs, drags, Android's back gesture, keyboard, scrim,
  reduced motion.
- `sheet_page_view.dart`: the layout of one content, and the fade between two.
- `sheet_scroll.dart`: hands a drag back and forth between the body and the sheet.
- `sheet_detent.dart`: detent heights and momentum projection, plain maths.
