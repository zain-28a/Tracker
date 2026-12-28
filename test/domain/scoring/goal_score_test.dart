import 'package:disciline/domain/models/models.dart';
import 'package:disciline/domain/scoring/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

const double _hour = 3600;

void main() {
  group('at least X', () {
    const goal = Goal.atLeast(8 * _hour);

    test('nothing done scores 0', () => expect(goalScore(goal, 0), 0));
    test('half done scores a half', () => expect(goalScore(goal, 4 * _hour), 0.5));
    test('exactly at the goal scores 1', () => expect(goalScore(goal, 8 * _hour), 1));
    test('over the goal stays at 1', () => expect(goalScore(goal, 12 * _hour), 1));
    test('just under the goal is not 1', () {
      expect(goalScore(goal, 8 * _hour - 1), lessThan(1));
      expect(isMetScore(goalScore(goal, 8 * _hour - 1)!), isFalse);
    });
    test('a target of zero is always met', () {
      expect(goalScore(const Goal.atLeast(0), 0), 1);
      expect(goalScore(const Goal.atLeast(0), 5), 1);
    });
    test('a negative total counts as zero', () => expect(goalScore(goal, -10), 0));
  });

  group('at most X (the inverse goal), limit 2 hours', () {
    const goal = Goal.atMost(2 * _hour);

    test('zero is within the limit', () => expect(goalScore(goal, 0), 1));
    test('under the limit scores 1', () => expect(goalScore(goal, 1 * _hour), 1));
    test('exactly at the limit scores 1', () => expect(goalScore(goal, 2 * _hour), 1));
    test('3 hours scores 0.667', () {
      expect(goalScore(goal, 3 * _hour), closeTo(0.667, 0.0005));
      expect(goalScore(goal, 3 * _hour), closeTo(2 / 3, 1e-12));
    });
    test('4 hours scores 0.5', () => expect(goalScore(goal, 4 * _hour), 0.5));
    test('10 hours scores 0.2', () => expect(goalScore(goal, 10 * _hour), closeTo(0.2, 1e-12)));
    test('one second over is just under 1', () {
      final score = goalScore(goal, 2 * _hour + 1)!;
      expect(score, lessThan(1));
      expect(score, greaterThan(0.999));
    });
    test('at most zero: zero is met, anything else scores 0', () {
      expect(goalScore(const Goal.atMost(0), 0), 1);
      expect(goalScore(const Goal.atMost(0), 3), 0);
    });
  });

  group('between X and Y', () {
    const goal = Goal.between(7 * _hour, 9 * _hour);

    test('inside scores 1', () => expect(goalScore(goal, 8 * _hour), 1));
    test('at the lower bound scores 1', () => expect(goalScore(goal, 7 * _hour), 1));
    test('at the upper bound scores 1', () => expect(goalScore(goal, 9 * _hour), 1));
    test('below scores total / X', () {
      expect(goalScore(goal, 3.5 * _hour), 0.5);
      expect(goalScore(goal, 0), 0);
    });
    test('above scores Y / total', () {
      expect(goalScore(goal, 12 * _hour), 0.75);
      expect(goalScore(goal, 18 * _hour), 0.5);
    });
    test('equal bounds behave as an exact target', () {
      const exact = Goal.between(10, 10);
      expect(goalScore(exact, 10), 1);
      expect(goalScore(exact, 5), 0.5);
      expect(goalScore(exact, 20), 0.5);
    });
  });

  test('no goal has no score', () => expect(goalScore(const Goal.none(), 5), isNull));

  group('configScore', () {
    test('yes/no has the implicit goal "done": 1 or 0', () {
      const config = ScoringConfig(
        primaryFieldId: 'f',
        primaryFieldType: FieldType.yesNo,
        goal: Goal.none(),
      );
      expect(config.hasGoal, isTrue);
      expect(configScore(config, 1), 1);
      expect(configScore(config, 0), 0);
    });

    test('a field that cannot be measured is never scored', () {
      const config = ScoringConfig(
        primaryFieldId: 'f',
        primaryFieldType: FieldType.text,
        goal: Goal.atLeast(1),
      );
      expect(config.hasGoal, isFalse);
      expect(configScore(config, 1), isNull);
    });

    test('a time of day is measured from the start of the logical day', () {
      // "In bed by 23:30" with a 05:00 day start: 00:30 is later, not earlier.
      const config = ScoringConfig(
        primaryFieldId: 'f',
        primaryFieldType: FieldType.timeOfDay,
        goal: Goal.atMost(23 * 60 + 30),
      );
      double at(int hour, int minute) => TimeOfDayValue.at(hour, minute).measure(dayStartHour: 5)!;
      expect(configScore(config, at(22, 0)), 1);
      expect(configScore(config, at(23, 30)), 1);
      expect(configScore(config, at(0, 30)), closeTo(1110 / 1170, 1e-12));
      expect(at(5, 0), 0);
      expect(at(4, 59), 1439);
    });
  });

  group('a time window', () {
    ScoringConfig window(int from, int to) => ScoringConfig(
      primaryFieldId: 'f',
      primaryFieldType: FieldType.timeOfDay,
      goal: Goal.between(from * 60, to * 60),
    );
    double at(int hour, int minute) => TimeOfDayValue.at(hour, minute).measure(dayStartHour: 5)!;

    test('can cross midnight: between 23:00 and 01:00', () {
      final config = window(23, 1);
      expect(configScore(config, at(23, 0)), 1);
      expect(configScore(config, at(0, 10)), 1);
      expect(configScore(config, at(1, 0)), 1);
      expect(configScore(config, at(22, 0)), closeTo(1020 / 1080, 1e-12));
      expect(configScore(config, at(2, 0)), closeTo(1200 / 1260, 1e-12));
    });

    test('can straddle the day start: between 04:00 and 06:00', () {
      final config = window(4, 6);
      expect(configScore(config, at(4, 0)), 1);
      expect(configScore(config, at(4, 59)), 1);
      expect(configScore(config, at(5, 0)), 1);
      expect(configScore(config, at(6, 0)), 1);
      expect(configScore(config, at(7, 0)), 0.5);
      expect(configScore(config, at(3, 0)), closeTo(1320 / 1380, 1e-12));
    });
  });

  group('goal validity', () {
    const number = FieldType.number;
    test('accepts sensible goals', () {
      expect(const Goal.none().isValidFor(number), isTrue);
      expect(const Goal.atLeast(0).isValidFor(number), isTrue);
      expect(const Goal.between(1, 1).isValidFor(number), isTrue);
    });
    test('rejects negative, infinite and reversed values', () {
      expect(const Goal.atLeast(-1).isValidFor(number), isFalse);
      expect(const Goal.atMost(double.infinity).isValidFor(number), isFalse);
      expect(const Goal.atMost(double.nan).isValidFor(number), isFalse);
      expect(const Goal.between(5, 2).isValidFor(number), isFalse);
    });
    test('a time of day may run past midnight but must be a time', () {
      expect(const Goal.between(1380, 60).isValidFor(FieldType.timeOfDay), isTrue);
      expect(const Goal.atMost(1439).isValidFor(FieldType.timeOfDay), isTrue);
      expect(const Goal.atMost(1440).isValidFor(FieldType.timeOfDay), isFalse);
    });
  });
}
