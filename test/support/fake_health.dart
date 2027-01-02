// A health store in memory, with every state the real one can be in.

import 'package:disciline/data/health/health_source.dart';
import 'package:disciline/domain/health/health_data.dart';

/// Holds what a test puts into it.
class FakeHealth implements HealthSource {
  /// What the store answers.
  HealthAvailability state = HealthAvailability.available;

  /// What may be read now.
  HealthGrant grant = (sleep: false, heart: false);

  /// What the user allows on the next request.
  HealthGrant onRequest = (sleep: true, heart: true);

  /// The recorded sleep.
  SleepData recordedSleep = const SleepData();

  /// The recorded heart rate.
  List<HeartSample> recordedHeart = const <HeartSample>[];

  /// Thrown by the reads when set.
  Object? failure;

  /// Thrown by reading the sleep alone when set.
  Object? sleepFailure;

  /// How often the permission screen was shown.
  int requests = 0;

  /// How often the install page was opened.
  int installs = 0;

  /// How often data was read.
  int reads = 0;

  @override
  bool isSupported = true;

  @override
  Future<HealthAvailability> availability() async => state;

  @override
  Future<HealthGrant> granted() async => grant;

  @override
  Future<bool> requestAccess() async {
    requests++;
    grant = onRequest;
    return grant.sleep || grant.heart;
  }

  /// How often the page of the system was opened.
  int settingsPages = 0;

  @override
  Future<void> openSettings() async => settingsPages++;

  @override
  Future<void> install() async => installs++;

  @override
  Future<SleepData> sleep(DateTime from, DateTime to) async {
    reads++;
    if (sleepFailure ?? failure case final failure?) throw failure;
    return recordedSleep;
  }

  @override
  Future<List<HeartSample>> heartRate(DateTime from, DateTime to) async {
    reads++;
    if (failure case final failure?) throw failure;
    return recordedHeart;
  }
}
