import 'package:disciline/ui/sheets/sheet_detent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final all = SheetMetrics(available: 1000, content: 300, detents: SheetDetent.values.toSet());

  test('heights: content, a little over half, everything', () {
    expect(all.heightOf(SheetDetent.compact), 300);
    expect(all.heightOf(SheetDetent.half), 560);
    expect(all.heightOf(SheetDetent.full), 1000);
    expect((all.smallest, all.largest), (300, 1000));
  });

  test('compact stops at half when it can grow, at the top when it cannot', () {
    SheetMetrics of(Set<SheetDetent> detents) =>
        SheetMetrics(available: 1000, content: 900, detents: detents);
    expect(of(<SheetDetent>{SheetDetent.compact}).smallest, 900);
    expect(of(<SheetDetent>{SheetDetent.compact, SheetDetent.full}).smallest, 560);
  });

  test('a missing detent falls back to the nearest', () {
    final m = SheetMetrics(
      available: 1000,
      content: 300,
      detents: <SheetDetent>{SheetDetent.compact},
    );
    expect(m.nearest(SheetDetent.full), SheetDetent.compact);
    expect(m.heightOf(SheetDetent.half), 300);
  });

  test('a slow release goes to the nearest detent', () {
    expect(all.target(320, 0), SheetDetent.compact);
    expect(all.target(450, 0), SheetDetent.half);
    expect(all.target(900, 0), SheetDetent.full);
    expect(all.target(100, 0), isNull);
  });

  test('momentum is projected', () {
    expect(all.target(560, 700), SheetDetent.full);
    expect(all.target(560, -500), SheetDetent.compact);
    expect(all.target(300, -600), isNull);
    expect(all.target(1000, -5000), isNull);
    expect(all.target(100, 5000), SheetDetent.full);
  });

  test('a sheet that must stay always has a target', () {
    expect(all.target(50, -4000, dismissible: false), SheetDetent.compact);
  });
}
