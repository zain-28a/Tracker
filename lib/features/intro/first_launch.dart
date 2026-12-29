import '../../app/app_scope.dart';

/// Whether to greet the user with the introduction: only at a first launch,
/// never someone who already has anything stored. Settings written by a
/// version that did not know the introduction count too.
///
/// Such a user is marked as having seen it, so that emptying the app
/// later does not bring it up.
Future<bool> needsIntro(AppServices app) async {
  if (app.settings.value.introSeen) return false;
  final repositories = app.repositories;
  final stored = await repositories.settings.read();
  final hasData =
      (stored != null && !stored.containsKey('introSeen')) ||
      (await repositories.trackers.all(includeDeleted: true)).isNotEmpty ||
      (await repositories.tasks.tasks.all(includeDeleted: true)).isNotEmpty ||
      (await repositories.notes.all(includeDeleted: true)).isNotEmpty ||
      (await repositories.agenda.series.all(includeDeleted: true)).isNotEmpty ||
      (await repositories.categories.all(includeDeleted: true)).isNotEmpty ||
      (await repositories.tasks.lists.all(includeDeleted: true)).isNotEmpty ||
      (await repositories.noteFolders.all(includeDeleted: true)).isNotEmpty;
  if (hasData) await app.settings.update((s) => s.copyWith(introSeen: true));
  return !hasData;
}
