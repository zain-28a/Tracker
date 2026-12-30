import 'package:disciline/core/time/logical_day.dart';
import 'package:disciline/domain/health/health_data.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const day = LogicalDay();
  final dates = day.lastDays(LogicalDate(2026, 12, 28), 3).toList();
  DateTime at(int date, int hour, [int minute = 0]) => DateTime(2026, 12, date, hour, minute);

  test('a sleep counts whole for the logical day it began on', () {
    final days = healthDays(
      dates,
      day: day,
      sleep: SleepData(
        sessions: <HealthSpan>[
          // Across midnight and past five: still the 26th.
          HealthSpan(at(26, 23), at(27, 7)),
          // Began at 01:00 on the 28th, which is the 27th.
          HealthSpan(at(28, 1), at(28, 8)),
          HealthSpan(at(28, 14), at(28, 15)),
        ],
      ),
    );
    expect(days.map((d) => d.asleep.inHours), <int>[8, 7, 1]);
    expect(days.last.sleeps, <HealthSpan>[HealthSpan(at(28, 14), at(28, 15))]);
  });

  test('two records of one night are joined, and time awake is taken off once', () {
    final days = healthDays(
      dates,
      day: day,
      sleep: SleepData(
        sessions: <HealthSpan>[
          HealthSpan(at(27, 23), at(28, 6)),
          HealthSpan(at(27, 23, 30), at(28, 7)),
        ],
        awake: <HealthSpan>[
          HealthSpan(at(28, 2), at(28, 2, 20)),
          HealthSpan(at(28, 2, 10), at(28, 2, 30)),
          // Outside every session.
          HealthSpan(at(28, 12), at(28, 13)),
        ],
      ),
    );
    expect(days[1].sleeps, <HealthSpan>[HealthSpan(at(27, 23), at(28, 7))]);
    expect(days[1].asleep, const Duration(hours: 7, minutes: 30));
  });

  test('heart rate by logical day, with nothing where there are no readings', () {
    final days = healthDays(
      dates,
      day: day,
      heart: <HeartSample>[
        HeartSample(at(28, 4, 59), 50),
        HeartSample(at(28, 5), 60),
        HeartSample(at(28, 9), 101),
        HeartSample(at(28, 10), 0),
      ],
    );
    expect(days[0].heart, isNull);
    expect(days[1].heart!.average, 50);
    expect((days[2].heart!.min, days[2].heart!.average, days[2].heart!.max), (60, 81, 101));
    expect(days[2].hasSleep, isFalse);
  });
}
