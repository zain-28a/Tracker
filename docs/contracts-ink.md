# Contracts: ink

The drawing area of a note. Everything is exported by `lib/ui/ink/ink.dart`; how it works inside is
in `lib/ui/ink/README.md`.

## Storing a drawing

```dart
enum InkBackground { plain, ruled, grid, dotted }
class InkDocument {                       // immutable, value equality
  InkDocument({double pageWidth = 400, double pageHeight = 560,
      InkBackground background = InkBackground.plain, Iterable<InkStroke> strokes = const []});
  factory InkDocument.fromJson(Object? json, [String path]);   // throws ModelFormatException
  Map<String, Object?> toJson();
  InkDocument copyWith({pageWidth, pageHeight, background, strokes});
  final double pageWidth, pageHeight; final InkBackground background;
  final List<InkStroke> strokes;          // bottom first, unmodifiable
  bool get isEmpty;
}
enum InkBrush { pen, highlighter }
class InkStroke { /* immutable: brush, color (0xAARRGGBB), width, points */ }
```

The model files use no Flutter types, but they live in `lib/ui`. An ink block in `lib/domain`
should keep the JSON map as it is and let the note screen turn it into an `InkDocument`.

```
{"v":1, "w":400, "h":560, "bg":"ruled",
 "s":[{"t":"p", "c":4294967295, "w":2.6, "d":"...", "p":"...", "i":"..."}]}
```

`t` is `p` (pen) or `h` (highlighter), `c` the colour, `w` the width. `d` holds the positions in
steps of 1/20 page unit, `p` the pressure and `i` the tilt; the last two are left out when they
carry nothing. All three are base64 VLQ differences, safe in JSON: roughly two characters a point
for positions, one for pressure.

## Drawing

```dart
class InkController extends ChangeNotifier {   // owned and disposed by the screen
  InkController({InkDocument? document, int historyLimit = 200, double maxZoom = 6});
  ValueListenable<InkDocument> get document;   // listen to save
  bool get isInteracting;                      // pen or eraser is down
  void load(InkDocument document);             // forgets the history

  InkTool tool;                                // pen (default), highlighter, eraser, lasso
  int penColor; double penWidth;               // white by default
  int highlighterColor; double highlighterWidth;
  InkEraserMode eraserMode; double eraserWidth;   // partial (default) or stroke; screen pixels
  InkFingerMode fingerMode;                    // automatic (default), draw, pan
  bool stylusSeen;                             // settable, to restore from a setting
  bool get fingerDraws;

  VoidCallback? onEdit;                        // after each edit that undo can take back
  bool get canUndo, canRedo;
  void undo(); void redo(); void clear();      // clear can be undone
  void setBackground(InkBackground background);        // not part of undo
  void setPageSize(double width, double height);       // not part of undo
  final InkViewport viewport;                  // listenable: zoom, glideTo(1)
}
class InkCanvas extends StatefulWidget {
  const InkCanvas({required InkController controller, required String semanticLabel,
      bool enabled = true, int maxPictureBytes = 64 << 20,
      InkTone tone = InkTone.dark, bool paintsPage = true, ui.Image? standIn,
      ValueChanged<double>? onScrollAround});      // see contracts-notes-screens.md
}
class InkPreview extends StatelessWidget {     // a still picture, for lists
  const InkPreview({required InkDocument document, required String semanticLabel,
      double maxHeight = double.infinity});
}
abstract final class InkStyle {                // what a toolbar offers; the first is the default
  static const List<int> penPalette, highlighterPalette;
  static const List<double> penWidths, highlighterWidths, eraserWidths;   // [1] is the default
}
```

- The controller notifies on tool, undo and finished-content changes, not while the pen moves, so
  a toolbar can rebuild on it. `document` changes once per stroke, but with every movement while
  erasing: save after a short pause.
- `InkCanvas` needs a bounded size. Zoom 1 fits the page's width. For a block inside a note, give
  it the page's proportions; then one finger in pan mode scrolls the note, not the page.
- Call `viewport.glideTo(1)` for a "show the whole page" button.
- The canvas plays no feedback and handles no undo shortcut: the toolbar and the screen do.

## Choosing strokes

```dart
ink.tool = InkTool.lasso;                      // a loop chooses, a tap takes the stroke under it
bool hasSelection; Rect? selection; List<InkStroke> selectedStrokes;
void recolorSelection(int color); void deleteSelection(); void clearSelection(); void selectAll();
void paste(List<InkStroke> strokes, Offset at);   // chosen afterwards
```

Drawing the frame moves what is chosen, a corner resizes it, line widths and all, within the page. Each
is one step to undo. While it is in the hand, `document` still holds the strokes at their old places.

## A sheet over something else

`InkController.over(document:, place:)` with `InkCanvas.over(controller:, moves:, skips:)` lies over content
that scrolls and changes and lets through what it has no use for. `place` tells where the sheet is; strokes
have an `anchor`, set through `anchoring`, and follow it through `arranging` and `placing`. See
`contracts-notes-screens.md`.

## What the pointers do

| Pointer | Effect |
| --- | --- |
| Stylus | Draws. Its eraser end, or its button, erases |
| One finger | Draws; once a stylus is seen (`automatic`), moves the page |
| Two fingers | Zoom and move. A mark begun by the first finger is taken back |
| Touch while a stylus is down, or within 0.4 s of it | A palm: ignored until lifted |
| Mouse | Main button draws, the others move the page |
| Wheel, trackpad | Moves the page, then what surrounds it; with Ctrl or ⌘, or a pinch, zooms |
