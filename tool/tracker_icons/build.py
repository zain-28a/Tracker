"""Builds the tracker icons from catalog.txt.

Writes the two subset fonts (assets/fonts/TrackerIcons-Fill.ttf and -Line.ttf)
and the Dart table (lib/features/trackers/icons/icon_catalog.g.dart).

    pip install fonttools
    npm pack @phosphor-icons/web@2.1.2   # MIT licence; unpack it somewhere
    python3 tool/tracker_icons/build.py <unpacked>/package/src

Without a source folder only the Dart table is written, and only if every
glyph is already in the fonts: enough after changing names and search words.
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent.parent
FONTS = ROOT / "assets" / "fonts"
DART = ROOT / "lib" / "features" / "trackers" / "icons" / "icon_catalog.g.dart"
CODES = HERE / "glyphs.json"
FORMS = {"Fill": ("fill", "Phosphor-Fill.ttf"), "Line": ("regular", "Phosphor.ttf")}


def read_catalog():
    """The groups in order: [(name, [(key, glyph, english words, arabic words)])]."""
    groups, keys = [], set()
    for number, line in enumerate((HERE / "catalog.txt").read_text("utf8").splitlines(), 1):
        line = line.strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("["):
            groups.append((line.strip("[]"), []))
            continue
        head, english, arabic = (part.strip() for part in line.split("|"))
        key, _, glyph = head.partition("=")
        if not re.fullmatch(r"[a-z][a-z0-9-]*", key):
            sys.exit(f"catalog.txt:{number}: bad key {key!r}")
        if key in keys:
            sys.exit(f"catalog.txt:{number}: {key} is there twice")
        if "," in arabic or "،" in english:
            sys.exit(f"catalog.txt:{number}: the comma of the other language")
        keys.add(key)
        words = [w.strip() for w in english.split(",")], [w.strip() for w in arabic.split("،")]
        groups[-1][1].append((key, glyph or key, *words))
    return groups


def source_codes(source):
    """Name to code point, checked to be the same in both forms."""
    tables = []
    for folder, _ in FORMS.values():
        icons = json.loads((source / folder / "selection.json").read_text())["icons"]
        table = {}
        for icon in icons:
            for name in icon["properties"]["name"].split(","):
                table[re.sub(r"-(fill|regular)$", "", name.strip())] = icon["properties"]["code"]
        tables.append(table)
    fill, line = tables
    return {name: code for name, code in fill.items() if line.get(name) == code}


def subset(source, codes):
    from fontTools import subset as ft
    from fontTools.ttLib import TTFont

    for form, (folder, file) in FORMS.items():
        font = TTFont(source / folder / file)
        options = ft.Options()
        options.layout_features = []
        options.hinting = False
        options.glyph_names = False
        options.name_IDs = [0, 1, 2, 13, 14]
        subsetter = ft.Subsetter(options)
        subsetter.populate(unicodes=codes)
        subsetter.subset(font)
        # The source leaves every left side bearing at 0, which makes some
        # rasterisers push each drawing against the left edge.
        glyphs, metrics = font["glyf"], font["hmtx"].metrics
        for name, (advance, _) in metrics.items():
            glyphs[name].recalcBounds(glyphs)
            metrics[name] = (advance, getattr(glyphs[name], "xMin", 0))
        for record in font["name"].names:
            if record.nameID == 1:
                record.string = f"TrackerIcons{form}"
        out = FONTS / f"TrackerIcons-{form}.ttf"
        font.save(out)
        print(out.relative_to(ROOT), out.stat().st_size, "bytes")


def dart(groups, codes):
    lines = [
        "// Written by tool/tracker_icons/build.py from catalog.txt. Do not edit.",
        "",
        "import 'package:flutter/widgets.dart';",
        "",
        "import 'icon_entry.dart';",
        "",
        "/// Every icon, in the order of the picker.",
        "const List<IconEntry> iconCatalog = <IconEntry>[",
    ]
    for group, rows in groups:
        for key, glyph, english, arabic in rows:
            code = f"0x{codes[glyph]:x}"
            lines += [
                "  IconEntry(",
                f"    key: '{key}',",
                f"    group: IconGroup.{group},",
                f"    filled: IconData({code}, fontFamily: 'TrackerIconsFill'),",
                f"    outline: IconData({code}, fontFamily: 'TrackerIconsLine'),",
                f"    english: '{', '.join(english)}',",
                f"    arabic: '{'، '.join(arabic)}',",
                "  ),",
            ]
    lines += ["];", ""]
    DART.parent.mkdir(parents=True, exist_ok=True)
    DART.write_text("\n".join(lines), "utf8")


def main():
    groups = read_catalog()
    wanted = sorted({row[1] for _, rows in groups for row in rows})
    source = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    known = source_codes(source) if source else json.loads(CODES.read_text())
    missing = [name for name in wanted if name not in known]
    if missing:
        sys.exit(f"no such glyph: {', '.join(missing)}")
    codes = {name: known[name] for name in wanted}
    if source:
        subset(source, codes.values())
        CODES.write_text(json.dumps(codes, indent=0) + "\n")
    dart(groups, codes)
    print(sum(len(rows) for _, rows in groups), "icons,", len(wanted), "glyphs")


main()
