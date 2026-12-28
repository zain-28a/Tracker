/// The app's persistent data, behind interfaces.
///
/// This is the seam the data layer fills in: it gains one getter per
/// repository (trackers, entries, categories, timer state) and the
/// sembast-backed implementation. Widgets reach it through
/// `AppScope.of(context).repositories` and never open a database themselves.
abstract interface class Repositories {
  /// Releases the underlying storage. Called when the app shuts down, and by
  /// tests.
  Future<void> close();
}

/// A [Repositories] with no storage behind it: what the app holds before the
/// data layer exists, and what widget tests use when they touch no data.
class DetachedRepositories implements Repositories {
  /// Creates the storage-less set.
  const DetachedRepositories();

  @override
  Future<void> close() async {}
}
