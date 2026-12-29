import '../../domain/models/category.dart';
import '../../domain/models/stored_record.dart';
import 'service_context.dart';
import 'service_lanes.dart';
import 'undo_token.dart';

/// The use cases on categories.
class CategoryService {
  /// Creates the service.
  const CategoryService(this._context);

  final ServiceContext _context;

  /// Creates a category named [name] at the end of the list.
  Future<Category> create(String name) => _context.inLane(ServiceLane.categories, () async {
    final repo = _context.repositories.categories;
    final now = _context.now();
    final others = await repo.all();
    final last = others.fold<int>(-1, (max, c) => c.sortOrder > max ? c.sortOrder : max);
    final category = Category(
      id: _context.ids.newId(),
      name: name.trim(),
      sortOrder: last + 1,
      createdAt: now,
      updatedAt: now,
    );
    await repo.save(category);
    return category;
  });

  /// Renames the category [id].
  Future<void> rename(String id, String name) => _context.inLane(ServiceLane.categories, () async {
    final repo = _context.repositories.categories;
    final category = await repo.get(id);
    if (category == null || category.isDeleted) throw RecordNotFoundException('category', id);
    await repo.save(category.copyWith(name: name.trim(), updatedAt: _context.now()));
  });

  /// Soft-deletes the category and returns the token that undoes it. Its
  /// trackers keep pointing at it and are shown without a category until
  /// it is restored.
  Future<UndoToken> delete(String id) async {
    await _context.inLane(
      ServiceLane.categories,
      () => _context.repositories.categories.softDelete(<String>[id], _context.now()),
    );
    return UndoToken(() => restore(id));
  }

  /// Restores a deleted category.
  Future<void> restore(String id) => _context.inLane(
    ServiceLane.categories,
    () => _context.repositories.categories.restore(<String>[id], _context.now()),
  );

  /// Sets the order of the categories to [orderedIds].
  Future<void> reorder(List<String> orderedIds) => _context.inLane(
    ServiceLane.categories,
    () => _context.repositories.categories.reorder(orderedIds, _context.now()),
  );
}
