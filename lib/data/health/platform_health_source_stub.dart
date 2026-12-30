import 'health_source.dart';

/// The web has no health store.
HealthSource platformHealthSource() => const NoHealth();
