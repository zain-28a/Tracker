import 'package:disciline/domain/models/models.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';

void main() {
  late DataHarness h;

  setUp(() async => h = await DataHarness.open());
  tearDown(() => h.repositories.close());

  test('categories created at the same moment get different places', () async {
    final service = h.services.categoryService;
    final made = await Future.wait(<Future<Category>>[service.create('a'), service.create('b')]);
    expect(made.map((c) => c.sortOrder), <int>[0, 1]);
  });

  test('a rename that overlaps a delete does not bring the category back', () async {
    final service = h.services.categoryService;
    final category = await service.create('a');
    await Future.wait(<Future<void>>[
      service.rename(category.id, 'b'),
      service.delete(category.id),
    ]);
    final stored = (await h.repositories.categories.get(category.id))!;
    expect((stored.name, stored.isDeleted), ('b', true));
  });
}
