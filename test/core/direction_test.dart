import 'package:disciline/core/direction.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppFormat.number', () {
    test('groups thousands and trims trailing zeros', () {
      expect(AppFormat.number(0), '0');
      expect(AppFormat.number(90), '90');
      expect(AppFormat.number(1234.5), '1,234.5');
      expect(AppFormat.number(1234.5, grouping: false), '1234.5');
      expect(AppFormat.number(2.0), '2');
      expect(AppFormat.number(2.456), '2.46');
      expect(AppFormat.number(2.456, maxDecimals: 0), '2');
      expect(AppFormat.number(-3.5), '-3.5');
      expect(AppFormat.number(-0.001), '0');
    });

    test('uses Western digits only', () {
      final text = AppFormat.number(9876543.21);
      expect(RegExp(r'^[0-9.,]+$').hasMatch(text), isTrue);
    });

    test('percent is a whole number without the sign', () {
      expect(AppFormat.percent(0.784), '78');
      expect(AppFormat.percent(1), '100');
      expect(AppFormat.percent(0), '0');
    });
  });

  group('durations', () {
    test('timer', () {
      expect(AppFormat.timer(const Duration(seconds: 7)), '0:07');
      expect(AppFormat.timer(const Duration(minutes: 24, seconds: 10)), '24:10');
      expect(AppFormat.timer(const Duration(hours: 1, minutes: 24, seconds: 10)), '1:24:10');
      expect(
        AppFormat.timer(const Duration(hours: 1, minutes: 24, seconds: 10), padHours: true),
        '01:24:10',
      );
      expect(AppFormat.timer(const Duration(seconds: 45), padHours: true), '00:00:45');
      expect(AppFormat.timer(const Duration(hours: 123)), '123:00:00');
      expect(AppFormat.timer(const Duration(seconds: -5)), '0:00');
    });

    test('hoursMinutes drops seconds', () {
      expect(AppFormat.hoursMinutes(const Duration(hours: 1, minutes: 20)), '1:20');
      expect(AppFormat.hoursMinutes(const Duration(minutes: 45, seconds: 59)), '0:45');
      expect(AppFormat.hoursMinutes(const Duration(hours: 26, minutes: 5)), '26:05');
    });

    test('durationShort', () {
      String f(Duration d) =>
          AppFormat.durationShort(d, hourUnit: 'h', minuteUnit: 'min', secondUnit: 's');
      expect(f(const Duration(hours: 1, minutes: 20)), '1 h 20 min');
      expect(f(const Duration(hours: 2)), '2 h');
      expect(f(const Duration(minutes: 45, seconds: 30)), '45 min');
      expect(f(const Duration(seconds: 30)), '30 s');
      expect(f(Duration.zero), '0 min');
      expect(
        AppFormat.durationShort(
          const Duration(hours: 1, minutes: 20),
          hourUnit: 'س',
          minuteUnit: 'د',
          secondUnit: 'ث',
        ),
        '\u2067\u200F1 س 20 د\u200F\u2069',
      );
    });

    test('an Arabic duration reads right to left, even in left-to-right geometry', () {
      final text = AppFormat.durationShort(
        const Duration(hours: 1, minutes: 20),
        hourUnit: 'س',
        minuteUnit: 'د',
        secondUnit: 'ث',
      );
      for (final direction in TextDirection.values) {
        final painter = TextPainter(
          text: TextSpan(text: text),
          textDirection: direction,
        )..layout();
        double left(String part) {
          final at = text.indexOf(part);
          return painter
              .getBoxesForSelection(TextSelection(baseOffset: at, extentOffset: at + part.length))
              .single
              .left;
        }

        expect(left('1'), greaterThan(left('س')));
        expect(left('س'), greaterThan(left('20')));
        expect(left('20'), greaterThan(left('د')));
        painter.dispose();
      }
    });
  });

  group('clock times', () {
    test('12-hour with a marker', () {
      String f(int h, int m) => AppFormat.clock(h, m, use24Hour: false, am: 'AM', pm: 'PM');
      expect(f(0, 5), '12:05 AM');
      expect(f(5, 0), '5:00 AM');
      expect(f(12, 0), '12:00 PM');
      expect(f(19, 0), '7:00 PM');
      expect(AppFormat.clock(19, 0, use24Hour: false, am: 'ص', pm: 'م'), '7:00 م');
    });

    test('24-hour', () {
      expect(AppFormat.clock(5, 3, use24Hour: true, am: 'AM', pm: 'PM'), '05:03');
      expect(AppFormat.clock(19, 0, use24Hour: true, am: 'AM', pm: 'PM'), '19:00');
    });

    test('hour labels', () {
      expect(AppFormat.hourLabel(5, use24Hour: false, am: 'ص', pm: 'م'), '5 ص');
      expect(AppFormat.hourLabel(0, use24Hour: false, am: 'AM', pm: 'PM'), '12 AM');
      expect(AppFormat.hourLabel(17, use24Hour: true, am: 'AM', pm: 'PM'), '17:00');
    });
  });

  test('ltr wraps a figure in an isolate', () {
    final wrapped = AppFormat.ltr('90 / 120');
    expect(wrapped.codeUnitAt(0), 0x2066);
    expect(wrapped.codeUnitAt(wrapped.length - 1), 0x2069);
    expect(wrapped.substring(1, wrapped.length - 1), '90 / 120');
  });

  group('direction widgets', () {
    Future<List<TextDirection>> directions(WidgetTester tester, Locale locale) async {
      final seen = <TextDirection>[];
      var sign = 0.0;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: const <Locale>[Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(
            builder: (context) {
              seen.add(Directionality.of(context));
              sign = dirSign(context);
              return GeometryLtr(
                child: Builder(
                  builder: (context) {
                    seen.add(Directionality.of(context));
                    expect(dirSign(context), 1);
                    return ReadingDirection(
                      child: Builder(
                        builder: (context) {
                          seen.add(Directionality.of(context));
                          return const SizedBox();
                        },
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      );
      await tester.pump();
      expect(sign, seen.first == TextDirection.rtl ? -1 : 1);
      return seen;
    }

    testWidgets('Arabic: the app is RTL, geometry is LTR, text inside it RTL again', (
      tester,
    ) async {
      expect(await directions(tester, const Locale('ar')), <TextDirection>[
        TextDirection.rtl,
        TextDirection.ltr,
        TextDirection.rtl,
      ]);
    });

    testWidgets('English: everything is LTR', (tester) async {
      expect(await directions(tester, const Locale('en')), <TextDirection>[
        TextDirection.ltr,
        TextDirection.ltr,
        TextDirection.ltr,
      ]);
    });

    testWidgets('a row inside GeometryLtr keeps its order in Arabic', (tester) async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.rtl,
          child: GeometryLtr(
            child: Row(
              children: <Widget>[
                SizedBox(key: Key('first'), width: 10, height: 10),
                SizedBox(key: Key('second'), width: 10, height: 10),
              ],
            ),
          ),
        ),
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('first'))).dx,
        lessThan(tester.getTopLeft(find.byKey(const Key('second'))).dx),
      );
    });
  });
}
