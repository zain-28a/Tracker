import 'package:flutter/services.dart';
import 'package:health/health.dart';

import '../../domain/health/health_data.dart';
import 'health_source.dart';

/// Android's Health Connect, through the `health` plugin. A watch gets here
/// through its own app: for a Redmi watch, Mi Fitness writes to Health Connect.
class HealthConnectSource implements HealthSource {
  /// Creates the source.
  HealthConnectSource() : _health = Health();

  final Health _health;

  /// `HealthSettingsPlugin`.
  static const MethodChannel _channel = MethodChannel('disciline/health');

  static const List<HealthDataType> _types = <HealthDataType>[
    HealthDataType.SLEEP_SESSION,
    HealthDataType.HEART_RATE,
  ];

  static const List<HealthDataType> _awake = <HealthDataType>[
    HealthDataType.SLEEP_AWAKE,
    HealthDataType.SLEEP_AWAKE_IN_BED,
    HealthDataType.SLEEP_OUT_OF_BED,
  ];

  @override
  bool get isSupported => true;

  @override
  Future<HealthAvailability> availability() async => switch (await _health
      .getHealthConnectSdkStatus()) {
    HealthConnectSdkStatus.sdkAvailable => HealthAvailability.available,
    HealthConnectSdkStatus.sdkUnavailableProviderUpdateRequired => HealthAvailability.needsInstall,
    _ => HealthAvailability.unavailable,
  };

  Future<bool> _has(HealthDataType type) async =>
      await _health.hasPermissions(
        <HealthDataType>[type],
        permissions: <HealthDataAccess>[HealthDataAccess.READ],
      ) ??
      false;

  // One at a time: asked together, the answer is only "all or not".
  @override
  Future<HealthGrant> granted() async => (
    sleep: await _has(HealthDataType.SLEEP_SESSION),
    heart: await _has(HealthDataType.HEART_RATE),
  );

  @override
  Future<bool> requestAccess() => _health.requestAuthorization(
    _types,
    permissions: <HealthDataAccess>[for (final _ in _types) HealthDataAccess.READ],
  );

  @override
  Future<void> openSettings() => _channel.invokeMethod<void>('openSettings');

  @override
  Future<void> install() => _health.installHealthConnect();

  Future<List<HealthDataPoint>> _read(List<HealthDataType> types, DateTime from, DateTime to) =>
      _health.getHealthDataFromTypes(types: types, startTime: from, endTime: to);

  @override
  Future<SleepData> sleep(DateTime from, DateTime to) async {
    final points = await _read(<HealthDataType>[HealthDataType.SLEEP_SESSION, ..._awake], from, to);
    HealthSpan span(HealthDataPoint point) => HealthSpan(point.dateFrom, point.dateTo);
    return SleepData(
      sessions: <HealthSpan>[
        for (final point in points)
          if (point.type == HealthDataType.SLEEP_SESSION) span(point),
      ],
      awake: <HealthSpan>[
        for (final point in points)
          if (_awake.contains(point.type)) span(point),
      ],
    );
  }

  @override
  Future<List<HeartSample>> heartRate(DateTime from, DateTime to) async => <HeartSample>[
    for (final point in await _read(<HealthDataType>[HealthDataType.HEART_RATE], from, to))
      if (point.value case final NumericHealthValue value)
        HeartSample(point.dateFrom, value.numericValue.toDouble()),
  ];
}
