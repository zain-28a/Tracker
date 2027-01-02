import '../../domain/health/health_data.dart';

/// Whether the device's health store can be used.
enum HealthAvailability {
  /// There is a health store to ask.
  available,

  /// Health Connect has to be installed or updated first (Android 13 and
  /// older).
  needsInstall,

  /// It cannot be used here, for example in a work profile.
  unavailable,
}

/// Which kinds of data the user lets the app read.
typedef HealthGrant = ({bool sleep, bool heart});

/// The device's health store, read only. Sleep and heart rate, nothing else
/// (the owner's request). What is read through it is stored only
/// when the user links a tracker to it.
abstract interface class HealthSource {
  /// Whether this platform has one at all. When `false` the app shows nothing
  /// about health, and nothing else here is called.
  bool get isSupported;

  /// Whether the store is there.
  Future<HealthAvailability> availability();

  /// What may be read now. The user can take it back at any time.
  Future<HealthGrant> granted();

  /// Shows the system's permission screen for reading sleep and heart rate.
  /// `false` when nothing may be read afterwards, also because Android no
  /// longer shows the screen: it stops after the second refusal.
  Future<bool> requestAccess();

  /// Opens the page of the system where reading can be allowed by hand.
  Future<void> openSettings();

  /// Opens the store's page to install or update Health Connect.
  Future<void> install();

  /// The sleep that began in `[from, to)`.
  Future<SleepData> sleep(DateTime from, DateTime to);

  /// The heart-rate readings in `[from, to)`.
  Future<List<HeartSample>> heartRate(DateTime from, DateTime to);
}

/// For platforms without a health store.
class NoHealth implements HealthSource {
  /// Creates the empty source.
  const NoHealth();

  @override
  bool get isSupported => false;

  @override
  Future<HealthAvailability> availability() async => HealthAvailability.unavailable;

  @override
  Future<HealthGrant> granted() async => (sleep: false, heart: false);

  @override
  Future<bool> requestAccess() async => false;

  @override
  Future<void> openSettings() async {}

  @override
  Future<void> install() async {}

  @override
  Future<SleepData> sleep(DateTime from, DateTime to) async => const SleepData();

  @override
  Future<List<HeartSample>> heartRate(DateTime from, DateTime to) async => const <HeartSample>[];
}
