import 'dart:async';

import 'package:flutter/foundation.dart' hide Category;

import '../../../app/app_scope.dart';
import '../../../data/services/services.dart';
import '../../../domain/models/category.dart';
import '../../../domain/models/stored_record.dart';
import '../../../domain/models/tracker.dart';
import 'tracker_groups.dart';

/// Which trackers the library shows.
enum LibraryFilter {
  /// In use.
  active,

  /// Put aside.
  archived,

  /// Deleted in the last 30 days.
  deleted,
}

/// Takes back an action, for the undo toast.
typedef UndoAction = Future<void> Function();

/// The state of the Trackers screen: the trackers and categories from the
/// repositories, the filter, and every action on them.
///
/// A new order shows at once, before the database has confirmed it, so a
/// dropped row never jumps back for a frame.
class LibraryController extends ChangeNotifier {
  /// Starts listening to the repositories of [services].
  LibraryController(AppServices services)
    : _services = services,
      _trackerService = services.trackerService,
      _categoryService = services.categoryService {
    final trackers = services.repositories.trackers;
    final categories = services.repositories.categories;
    _subscriptions = <StreamSubscription<void>>[
      trackers.watchActive().listen((list) => _receive(() => _active = list)),
      trackers.watchArchived().listen((list) => _receive(() => _archived = list)),
      trackers.watchDeleted().listen((list) => _receive(() => _deleted = list)),
      categories.watchAll().listen((list) => _receive(() => _categories = list)),
      categories.watchDeleted().listen((list) => _receive(() => _deletedCategories = list)),
    ];
  }

  final AppServices _services;
  final TrackerService _trackerService;
  final CategoryService _categoryService;
  late final List<StreamSubscription<void>> _subscriptions;

  List<Tracker>? _active;
  List<Tracker>? _archived;
  List<Tracker>? _deleted;
  List<Category>? _categories;
  List<Category>? _deletedCategories;
  _PendingOrder? _pendingTrackers;
  _PendingOrder? _pendingCategories;
  LibraryFilter _filter = LibraryFilter.active;
  bool _disposed = false;

  /// Whether every list has arrived. Until then the screen stays blank
  /// rather than flash an empty state.
  bool get isReady =>
      _active != null &&
      _archived != null &&
      _deleted != null &&
      _categories != null &&
      _deletedCategories != null;

  /// The chosen filter.
  LibraryFilter get filter => _filter;
  set filter(LibraryFilter value) {
    if (value == _filter) return;
    _filter = value;
    notifyListeners();
  }

  /// The trackers in use, in the user's order.
  List<Tracker> get active {
    final list = _active ?? const <Tracker>[];
    final pending = _pendingTrackers;
    if (pending == null) return list;
    return pending.sort(<Tracker>[
      for (final tracker in list)
        pending.categories.containsKey(tracker.id)
            ? tracker.copyWith(categoryId: pending.categories[tracker.id])
            : tracker,
    ]);
  }

  /// The archived trackers.
  List<Tracker> get archived => _archived ?? const <Tracker>[];

  /// The deleted trackers, most recent first.
  List<Tracker> get deleted => _deleted ?? const <Tracker>[];

  /// The categories, in the user's order.
  List<Category> get categories {
    final list = _categories ?? const <Category>[];
    return _pendingCategories?.sort(list) ?? list;
  }

  /// The deleted categories, most recent first.
  List<Category> get deletedCategories => _deletedCategories ?? const <Category>[];

  /// The trackers in use by category, empty categories included.
  List<TrackerGroup> get activeGroups => groupTrackers(active, categories, keepEmpty: true);

  /// The archived trackers by category.
  List<TrackerGroup> get archivedGroups => groupTrackers(archived, categories);

  /// How many trackers in use or archived belong to the category [id].
  int countIn(String id) =>
      active.where((t) => t.categoryId == id).length +
      archived.where((t) => t.categoryId == id).length;

  /// How many whole days are left before a [record] deleted earlier is
  /// removed for good.
  int daysLeft(StoredRecord record) {
    final age = _services.clock.now().difference(record.deletedAt!);
    return (TrackerService.retention - age).inDays.clamp(0, TrackerService.retention.inDays);
  }

  // Trackers.

  /// Puts the tracker [id] in the group [groupId] just before [beforeId], or
  /// last. The lists change before this returns; the future completes when
  /// the change is stored.
  Future<void> move(String id, {required String groupId, String? beforeId}) async {
    final current = active;
    final groups = groupTrackers(current, categories, keepEmpty: true);
    final tracker = current.firstWhere((t) => t.id == id);
    final from = groups.firstWhere((g) => g.trackers.any((t) => t.id == id));
    final target = groups.where((g) => g.id == groupId).firstOrNull;
    final order = <String>[for (final t in current) t.id];
    final next = orderAfterMove(
      order,
      movedId: id,
      groupIds: <String>[...?target?.trackers.map((t) => t.id)],
      beforeId: beforeId,
    );
    final changesCategory = from.id != groupId;
    if (!changesCategory && listEquals(order, next)) return;

    final categoryId = groupId == TrackerGroup.noCategoryId ? null : groupId;
    final pending = _PendingOrder(next, <String, String?>{
      ...?_pendingTrackers?.categories,
      if (changesCategory) id: categoryId,
    });
    _pendingTrackers = pending;
    notifyListeners();
    try {
      if (changesCategory) await _trackerService.save(tracker.copyWith(categoryId: categoryId));
      await _trackerService.reorder(next);
    } catch (_) {
      if (_pendingTrackers == pending) _receive(() => _pendingTrackers = null);
      rethrow;
    }
  }

  /// Moves the tracker [id] by [step] places inside its group, for assistive
  /// technology.
  Future<void> moveBy(String id, int step) async {
    final group = activeGroups.firstWhere((g) => g.trackers.any((t) => t.id == id));
    final ids = <String>[for (final t in group.trackers) t.id];
    final from = ids.indexOf(id);
    final to = from + step;
    if (to < 0 || to >= ids.length) return;
    ids
      ..removeAt(from)
      ..insert(to, id);
    await move(id, groupId: group.id, beforeId: to + 1 < ids.length ? ids[to + 1] : null);
  }

  /// Gives the tracker [id] the category [categoryId], or none. It keeps
  /// its place in the overall order.
  Future<void> setCategory(String id, String? categoryId) async {
    final tracker = await _services.repositories.trackers.get(id);
    if (tracker == null || tracker.categoryId == categoryId) return;
    await _trackerService.save(tracker.copyWith(categoryId: categoryId));
  }

  /// Archives the tracker [id].
  Future<UndoAction> archive(String id) async {
    await _trackerService.archive(id);
    return () => _trackerService.unarchive(id);
  }

  /// Brings the archived tracker [id] back into use.
  Future<UndoAction> unarchive(String id) async {
    await _trackerService.unarchive(id);
    return () => _trackerService.archive(id);
  }

  /// Deletes the tracker [id], softly.
  Future<UndoAction> delete(String id) async => (await _trackerService.delete(id)).undo;

  /// Restores the deleted tracker [id].
  Future<void> restore(String id) => _trackerService.restore(id);

  /// Copies the tracker [id] under the first free name from [nameOf], which
  /// is given 1, 2, 3 and so on. The copy goes right after the original when
  /// that is in use.
  Future<Tracker> duplicate(String id, {required String Function(int number) nameOf}) async {
    final taken = <String>{
      for (final t in <Tracker>[...active, ...archived]) t.name,
    };
    var number = 1;
    while (taken.contains(nameOf(number))) {
      number++;
    }
    final order = <String>[for (final t in active) t.id];
    final copy = await _trackerService.duplicate(id, name: nameOf(number));
    final index = order.indexOf(id);
    if (index >= 0) await _trackerService.reorder(order..insert(index + 1, copy.id));
    return copy;
  }

  // Categories.

  /// Whether another category than [exceptId] already has this [name].
  bool isCategoryNameTaken(String name, {String? exceptId}) {
    String fold(String text) => text.trim().toLowerCase();
    return categories.any((c) => c.id != exceptId && fold(c.name) == fold(name));
  }

  /// Creates a category at the end of the list.
  Future<Category> createCategory(String name) => _categoryService.create(name);

  /// Renames the category [id].
  Future<void> renameCategory(String id, String name) => _categoryService.rename(id, name);

  /// Deletes the category [id]; its trackers are then shown without one.
  Future<UndoAction> deleteCategory(String id) async => (await _categoryService.delete(id)).undo;

  /// Restores the deleted category [id], and with it the grouping.
  Future<void> restoreCategory(String id) => _categoryService.restore(id);

  /// Puts the category [id] just before [beforeId], or last. Shown at once.
  Future<void> moveCategory(String id, {String? beforeId}) async {
    final order = <String>[for (final c in categories) c.id];
    final next = orderAfterMove(order, movedId: id, groupIds: order, beforeId: beforeId);
    if (listEquals(order, next)) return;
    final pending = _PendingOrder(next, const <String, String?>{});
    _pendingCategories = pending;
    notifyListeners();
    try {
      await _categoryService.reorder(next);
    } catch (_) {
      if (_pendingCategories == pending) _receive(() => _pendingCategories = null);
      rethrow;
    }
  }

  /// Moves the category [id] by [step] places.
  Future<void> moveCategoryBy(String id, int step) async {
    final ids = <String>[for (final c in categories) c.id];
    final from = ids.indexOf(id);
    final to = from + step;
    if (from < 0 || to < 0 || to >= ids.length) return;
    ids
      ..removeAt(from)
      ..insert(to, id);
    await moveCategory(id, beforeId: to + 1 < ids.length ? ids[to + 1] : null);
  }

  void _receive(VoidCallback change) {
    if (_disposed) return;
    change();
    // Storage has caught up: from here on it speaks for itself.
    if (_pendingTrackers?.isStoredIn(_active ?? const <Tracker>[]) ?? false) {
      _pendingTrackers = null;
    }
    if (_pendingCategories?.isStoredIn(_categories ?? const <Category>[]) ?? false) {
      _pendingCategories = null;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

/// An order (and category changes) on its way to storage.
class _PendingOrder {
  _PendingOrder(List<String> order, this.categories)
    : _rank = <String, int>{for (final (i, id) in order.indexed) id: i};

  final Map<String, int> _rank;

  /// The new category of each moved tracker.
  final Map<String, String?> categories;

  /// [records] in this order; records it does not know come last.
  List<T> sort<T extends StoredRecord>(List<T> records) {
    final indexed = records.indexed.toList()
      ..sort((a, b) {
        final byRank = (_rank[a.$2.id] ?? _rank.length).compareTo(_rank[b.$2.id] ?? _rank.length);
        return byRank != 0 ? byRank : a.$1.compareTo(b.$1);
      });
    return <T>[for (final (_, record) in indexed) record];
  }

  /// Whether [records], as stored, already say the same.
  bool isStoredIn<T extends StoredRecord>(List<T> records) {
    for (final record in records) {
      if (record is Tracker &&
          categories.containsKey(record.id) &&
          categories[record.id] != record.categoryId) {
        return false;
      }
    }
    final sorted = sort(records);
    for (var i = 0; i < records.length; i++) {
      if (sorted[i].id != records[i].id) return false;
    }
    return true;
  }
}
