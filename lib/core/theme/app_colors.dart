import 'dart:ui';

/// Colour tokens of the "night" design, taken value for value from the
/// approved mock (`prototypes/direction-night.html`).
///
/// The screen is pure black and depth comes from light, not from grey fills.
/// Colour belongs to the user's data only: each tracker has its own colour.
abstract final class AppColors {
  /// The screen. Every page sits on pure black.
  static const Color black = Color(0xFF000000);

  /// Primary text, key figures and primary buttons.
  static const Color ink = Color(0xFFFFFFFF);

  /// Captions, units and inactive labels.
  static const Color muted = Color(0xFF9A9AA2);

  /// Body text that is quieter than [ink] but still read as content.
  static const Color soft = Color(0xFFD4D4DA);

  /// Inactive tab labels on glass.
  static const Color tabIdle = Color(0xFFC4C4CA);

  /// Hairline separators inside tiles and lists.
  static const Color hairline = Color(0xFF1C1C1F);

  /// Chevrons and other faint affordances.
  static const Color faint = Color(0xFF5A5A62);

  /// The grabber of a sheet.
  static const Color grabber = Color(0xFF4A4A50);

  /// Text and glyphs drawn on a white control.
  static const Color onWhite = Color(0xFF0A0A0B);

  // Tile: a slab lit from above.

  /// Face gradient of a tile, top to bottom, at [tileFaceStops].
  static const List<Color> tileFace = <Color>[
    Color(0xFF131315),
    Color(0xFF09090A),
    Color(0xFF040405),
  ];

  /// Stops of [tileFace].
  static const List<double> tileFaceStops = <double>[0, 0.38, 1];

  /// Face gradient of the hero tile, one step brighter, at [heroFaceStops].
  static const List<Color> heroFace = <Color>[
    Color(0xFF19191C),
    Color(0xFF0B0B0C),
    Color(0xFF040405),
  ];

  /// Stops of [heroFace].
  static const List<double> heroFaceStops = <double>[0, 0.45, 1];

  /// The 1 px rim of light along a tile's top edge (white at 17%).
  static const Color tileRimTop = Color(0x2BFFFFFF);

  /// The faint rims down a tile's sides (white at 3.5%).
  static const Color tileRimSide = Color(0x09FFFFFF);

  /// The top rim of the hero tile (white at 24%).
  static const Color heroRimTop = Color(0x3DFFFFFF);

  /// The side rims of the hero tile (white at 5%).
  static const Color heroRimSide = Color(0x0DFFFFFF);

  /// The lip of light just under a tile (white at 5%).
  static const Color tileLip = Color(0x0DFFFFFF);

  // Wells: tracks and fields cut into a surface.

  /// The floor of a well: progress tracks, segmented tracks, text fields.
  static const Color well = Color(0xFF000000);

  /// The faint light lip under a well (white at 10%).
  static const Color wellLip = Color(0x1AFFFFFF);

  /// The highlight along the top of a coloured fill inside a well (white at 50%).
  static const Color fillHighlight = Color(0x80FFFFFF);

  // Raised controls.

  /// Small raised surfaces (avatar, chips, delta pills), top to bottom.
  static const List<Color> raised = <Color>[Color(0xFF232326), Color(0xFF111113)];

  /// The top rim of a [raised] surface (white at 16%).
  static const Color raisedRim = Color(0x29FFFFFF);

  /// The selected thumb of a segmented control, top to bottom.
  static const List<Color> thumb = <Color>[Color(0xFF2C2C30), Color(0xFF151517)];

  /// The top rim of a [thumb] (white at 20%).
  static const Color thumbRim = Color(0x33FFFFFF);

  /// The face of a white button, top to bottom.
  static const List<Color> whiteButton = <Color>[Color(0xFFFFFFFF), Color(0xFFC9C9CE)];

  /// The face of the round add button, centre to edge.
  static const List<Color> addButton = <Color>[
    Color(0xFFFFFFFF),
    Color(0xFFFFFFFF),
    Color(0xFFECECEF),
  ];

  /// Stops of [addButton]; the gradient is centred at 50% across, 42% down.
  static const List<double> addButtonStops = <double>[0, 0.46, 1];

  // Floating chrome when it is not refractive.

  /// The tint of a frosted bar (rgba 18, 18, 20 at 90%).
  static const Color glassTint = Color(0xE6121214);

  /// The opaque face of the solid glass tier, top to bottom.
  static const List<Color> glassSolid = <Color>[Color(0xFF1C1C1E), Color(0xFF0E0E10)];

  /// The face of an opaque sheet.
  static const Color sheet = Color(0xFF0E0E10);

  /// The dim layer behind a sheet (black at 60%).
  static const Color scrim = Color(0x99000000);

  /// The keyboard focus ring.
  static const Color focusRing = Color(0xFFFFFFFF);

  /// Colours a user can give a tracker. The first five are the mock's data
  /// colours; the rest continue the same lightness and chroma.
  static const List<Color> trackerPalette = <Color>[
    Color(0xFF7FA2FF),
    Color(0xFF62D2A2),
    Color(0xFFF08FA8),
    Color(0xFF5CC8D9),
    Color(0xFFE3B25A),
    Color(0xFFB79CFF),
    Color(0xFFFF9E7A),
    Color(0xFFB8D96A),
  ];
}
