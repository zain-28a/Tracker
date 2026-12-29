// The Trackers screen over a real in-memory database, in both languages:
// filters, dragging, swipes with undo, restore, duplicate and categories.

import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/motion/pressable.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/domain/models/models.dart';
import 'package:disciline/features/trackers/library/library_controller.dart';
import 'package:disciline/features/trackers/library/tracker_row.dart';
import 'package:disciline/features/trackers/tracker_badge.dart';
import 'package:disciline/features/trackers/tracker_editor_screen.dart';
import 'package:disciline/features/trackers/trackers_screen.dart';
import 'package:flutter/material.dart' show Scaffold, TextField;
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/data_harness.dart';
import '../../support/domain_fixtures.dart';
import '../../support/test_app.dart';

/// The words the tests look for, by language.
const Map<String, Map<String, String>> _words = <String, Map<String, String>>{
  'en': <String, String>{
    'active': 'Active',
    'archived': 'Archived',
    'deleted': 'Deleted',
    'undo': 'Undo',
    'archive': 'Archive',
    'delete': 'Delete',
    'restore': 'Restore',
    'duplicate': 'Duplicate',
    'copy': 'Reading (copy)',
    'none': 'No category',
    'categories': 'Categories',
    'newCategory': 'New category',
    'save': 'Save',
    'taken': 'There is already a category with this name.',
    'deleteCategory': 'Delete category',
    'empty': 'There are no trackers yet. Create one for anything you want to follow.',
    'newTracker': 'New tracker',
    'more': 'Options for Reading',
    'moveDown': 'Move down',
    'category': 'Category',
  },
  'ar': <String, String>{
    'active': 'النشطة',
    'archived': 'المؤرشفة',
    'deleted': 'المحذوفة',
    'undo': 'تراجع',
    'archive': 'أرشفة',
    'delete': 'حذف',
    'restore': 'استعادة',
    'duplicate': 'إنشاء نسخة',
    'copy': 'Reading (نسخة)',
    'none': 'بلا تصنيف',
    'categories': 'التصنيفات',
    'newCategory': 'تصنيف جديد',
    'save': 'حفظ',
    'taken': 'يوجد تصنيف بهذا الاسم.',
    'deleteCategory': 'حذف التصنيف',
    'empty': 'لا توجد متتبعات بعد. أنشئ متتبعًا لأي شيء تريد متابعته.',
    'newTracker': 'متتبع جديد',
    'more': 'خيارات Reading',
    'moveDown': 'نقل إلى أسفل',
    'category': 'التصنيف',
  },
};

class _Library {
  _Library(this.tester, this.harness, this.language);

  final WidgetTester tester;
  final DataHarness harness;
  final String language;

  String word(String key) => _words[language]![key]!;
  double get sign => language == 'ar' ? -1 : 1;
  RecordingFeedback get feedback => harness.services.feedback as RecordingFeedback;

  /// Lets springs and the database settle, short of a toast's six seconds.
  Future<void> settle([int milliseconds = 1600]) async {
    for (var t = 0; t < milliseconds; t += 16) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  Future<void> tapText(String text) async {
    await tester.tap(find.text(text).hitTestable().last);
    await settle();
  }

  Future<void> tapLabel(String label) async {
    await tester.tap(
      find.byWidgetPredicate((w) => w is Pressable && w.semanticLabel == label).hitTestable().last,
    );
    await settle();
  }

  /// The trackers on screen, top to bottom.
  List<String> get rows {
    final found = find.byType(TrackerRow).evaluate().toList()
      ..sort((a, b) => _top(a).compareTo(_top(b)));
    return <String>[for (final e in found) (e.widget as TrackerRow).tracker.name];
  }

  static double _top(Element e) => (e.renderObject! as RenderBox).localToGlobal(Offset.zero).dy;

  Offset centreOf(String name) => tester.getCenter(find.text(name).last);

  /// Holds the row [name] until it lifts, carries it by [dy] and drops it.
  Future<void> carry(String name, double dy) async {
    final gesture = await tester.startGesture(centreOf(name));
    await tester.pump(const Duration(milliseconds: 400));
    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(Offset(0, dy / 10));
      await tester.pump(const Duration(milliseconds: 32));
    }
    await settle(300);
    await gesture.up();
    await settle();
  }

  /// Pulls the row [name] toward the start (+1) or the end (-1) and lets go.
  Future<void> swipe(String name, int direction) async {
    await tester.timedDrag(
      find.text(name).last,
      Offset(220 * sign * direction, 0),
      const Duration(milliseconds: 200),
    );
    await settle();
  }

  /// Waits for the database: its timers only run while the test pumps.
  Future<T> read<T>(Future<T> result) async {
    var done = false;
    result.whenComplete(() => done = true).ignore();
    while (!done) {
      await tester.pump(const Duration(milliseconds: 1));
    }
    return result;
  }

  Future<List<Tracker>> stored() => read(harness.repositories.trackers.all(includeDeleted: true));
  Future<List<Category>> categories() => read(harness.repositories.categories.all());
  Future<Tracker> named(String name) async => (await stored()).firstWhere((t) => t.name == name);
}

/// Study: Reading, Physics. Health: (nothing). None: Sleep.
Future<_Library> _open(
  WidgetTester tester,
  String language, {
  bool seed = true,
  MotionPreference motion = MotionPreference.system,
}) async {
  tester.view
    ..physicalSize = const Size(390, 844)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final harness = (await tester.runAsync(() async {
    final h = await DataHarness.open(
      settings: AppSettings(languageCode: language, motion: motion),
    );
    if (!seed) return h;
    final study = await h.services.categoryService.create('Study');
    await h.services.categoryService.create('Health');
    for (final (name, category) in <(String, String?)>[
      ('Reading', study.id),
      ('Sleep', null),
      ('Physics', study.id),
    ]) {
      await h.services.trackerService.save(
        trackerWith(id: name.toLowerCase(), categoryId: category).copyWith(name: name),
      );
    }
    return h;
  }))!;
  await pumpApp(tester, const Scaffold(body: TrackersScreen()), services: harness.services);
  final library = _Library(tester, harness, language);
  await library.settle(500);
  return library;
}

void main() {
  for (final language in <String>['en', 'ar']) {
    group(language, () {
      testWidgets('groups by category, empty ones included', (tester) async {
        final library = await _open(tester, language);
        expect(library.rows, <String>['Reading', 'Physics', 'Sleep']);
        expect(find.text('Study'), findsOneWidget);
        expect(find.text('Health'), findsOneWidget);
        expect(find.text(library.word('none')), findsOneWidget);
        expect(find.byType(TrackerBadge), findsNWidgets(3));
        // The badge sits at the reading start.
        final badge = tester.getCenter(find.byType(TrackerBadge).first).dx;
        expect((library.centreOf('Reading').dx - badge) * library.sign, greaterThan(0));
        expect(tester.takeException(), isNull);
      });

      testWidgets('empty state leads to the editor', (tester) async {
        final library = await _open(tester, language, seed: false);
        expect(find.text(library.word('empty')), findsOneWidget);
        await library.tapText(library.word('newTracker'));
        expect(
          tester.widget<TrackerEditorScreen>(find.byType(TrackerEditorScreen)).trackerId,
          isNull,
        );
      });

      testWidgets('a tap opens the editor on the tracker', (tester) async {
        final library = await _open(tester, language);
        await library.tapText('Physics');
        expect(
          tester.widget<TrackerEditorScreen>(find.byType(TrackerEditorScreen)).trackerId,
          'physics',
        );
      });

      testWidgets('dragging reorders inside a category', (tester) async {
        final library = await _open(tester, language);
        await library.carry('Reading', 60);
        expect(library.rows, <String>['Physics', 'Reading', 'Sleep']);
        expect(library.feedback.played, <FeedbackToken>[
          FeedbackToken.dragStart,
          FeedbackToken.dragSnap,
          FeedbackToken.dragDrop,
        ]);
        final all = await library.stored();
        final order = <String>[
          for (final t in all..sort((a, b) => a.sortOrder.compareTo(b.sortOrder))) t.name,
        ];
        expect(order, <String>['Sleep', 'Physics', 'Reading']);
      });

      testWidgets('dragging into another category moves the tracker there', (tester) async {
        final library = await _open(tester, language);
        final dy = library.centreOf('Health').dy + 50 - library.centreOf('Physics').dy;
        await library.carry('Physics', dy);
        final health = (await library.categories()).firstWhere((c) => c.name == 'Health');
        expect((await library.named('Physics')).categoryId, health.id);
        expect(library.rows, <String>['Reading', 'Physics', 'Sleep']);
        expect(library.centreOf('Physics').dy, greaterThan(library.centreOf('Health').dy));
      });

      testWidgets('putting a row back where it was stores nothing', (tester) async {
        final library = await _open(tester, language);
        final before = await library.stored();
        await library.carry('Reading', 5);
        expect(await library.stored(), before);
        expect(library.feedback.played.last, FeedbackToken.dragDrop);
      });

      testWidgets('swipe to archive, undo, and return from the archive', (tester) async {
        final library = await _open(tester, language);
        await library.swipe('Reading', 1);
        expect((await library.named('Reading')).isArchived, isTrue);
        expect(library.rows, <String>['Physics', 'Sleep']);

        await library.tapText(library.word('undo'));
        expect((await library.named('Reading')).isArchived, isFalse);
        expect(library.rows, <String>['Reading', 'Physics', 'Sleep']);

        await library.swipe('Reading', 1);
        await library.tapLabel(library.word('archived'));
        expect(library.rows, <String>['Reading']);
        await library.swipe('Reading', 1);
        expect((await library.named('Reading')).isArchived, isFalse);
        expect(library.rows, isEmpty);
      });

      testWidgets('swipe to delete, undo, and restore', (tester) async {
        final library = await _open(tester, language);
        await library.swipe('Sleep', -1);
        expect((await library.named('Sleep')).isDeleted, isTrue);
        expect(library.rows, <String>['Reading', 'Physics']);
        expect(find.text(library.word('none')), findsNothing);

        await library.tapText(library.word('undo'));
        expect(library.rows, <String>['Reading', 'Physics', 'Sleep']);

        await library.swipe('Sleep', -1);
        await library.tapLabel(library.word('deleted'));
        expect(library.rows, <String>['Sleep']);
        await library.tapLabel(library.word('restore'));
        expect((await library.named('Sleep')).isDeleted, isFalse);
        await library.tapLabel(library.word('active'));
        expect(library.rows, <String>['Reading', 'Physics', 'Sleep']);
      });

      testWidgets('the menu duplicates right after the original', (tester) async {
        final library = await _open(tester, language);
        await library.tapLabel(library.word('more'));
        await library.tapText(library.word('duplicate'));
        expect(library.rows, <String>['Reading', library.word('copy'), 'Physics', 'Sleep']);
        final copy = await library.named(library.word('copy'));
        expect(copy.categoryId, (await library.named('Reading')).categoryId);
        expect(library.feedback.played, contains(FeedbackToken.success));
      });

      testWidgets('the menu archives, deletes and changes the category', (tester) async {
        final library = await _open(tester, language);
        await library.tapLabel(library.word('more'));
        await library.tapText(library.word('category'));
        await library.tapText(library.word('none'));
        expect((await library.named('Reading')).categoryId, isNull);

        await library.tapLabel(library.word('more'));
        await library.tapText(library.word('delete'));
        expect((await library.named('Reading')).isDeleted, isTrue);
        expect(find.text(library.word('undo')), findsOneWidget);
      });

      testWidgets('categories: create, refuse a taken name, rename', (tester) async {
        final library = await _open(tester, language);
        await library.tapLabel(library.word('categories'));
        await library.tapLabel(library.word('newCategory'));
        await tester.enterText(find.byType(TextField), ' study ');
        await library.tapLabel(library.word('save'));
        expect(find.text(library.word('taken')), findsOneWidget);
        expect(library.feedback.played, contains(FeedbackToken.error));

        await tester.enterText(find.byType(TextField), 'Home');
        await library.tapLabel(library.word('save'));
        // Back in the list.
        await library.tapText('Home');
        await tester.enterText(find.byType(TextField), 'House');
        await library.tapLabel(library.word('save'));
        final names = <String>[for (final c in await library.categories()) c.name];
        expect(names, unorderedEquals(<String>['Study', 'Health', 'House']));
      });

      testWidgets('categories: drag to reorder', (tester) async {
        final library = await _open(tester, language);
        await library.tapLabel(library.word('categories'));
        await library.carry('Study', 60);
        final all = await library.categories();
        all.sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        expect(<String>[for (final Category c in all) c.name], <String>['Health', 'Study']);
      });

      testWidgets('categories: deleting frees the trackers, undo regroups them', (tester) async {
        final library = await _open(tester, language);
        await library.tapLabel(library.word('categories'));
        await library.tapText('Study');
        await library.tapLabel(library.word('deleteCategory'));
        Navigator.of(tester.element(find.byType(TrackersScreen))).pop();
        await library.settle(600);
        expect(find.text('Study'), findsNothing);
        expect(library.rows, <String>['Reading', 'Sleep', 'Physics']);

        await library.tapText(library.word('undo'));
        expect(find.text('Study'), findsOneWidget);
        expect(library.rows, <String>['Reading', 'Physics', 'Sleep']);
      });

      testWidgets('screen readers can move a row', (tester) async {
        final semantics = tester.ensureSemantics();
        final library = await _open(tester, language);
        final move = tester
            .widgetList<Semantics>(find.byType(Semantics))
            .firstWhere(
              (s) =>
                  s.properties.customSemanticsActions?.keys.any(
                    (a) => a.label == library.word('moveDown'),
                  ) ??
                  false,
            );
        move.properties.customSemanticsActions![CustomSemanticsAction(
          label: library.word('moveDown'),
        )]!();
        await library.settle();
        expect(library.rows, <String>['Physics', 'Reading', 'Sleep']);
        semantics.dispose();
      });
    });
  }

  testWidgets('reduced motion: dragging still works', (tester) async {
    final library = await _open(tester, 'en', motion: MotionPreference.reduced);
    await library.carry('Reading', 60);
    expect(library.rows, <String>['Physics', 'Reading', 'Sleep']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('holding a row at the edge scrolls the list', (tester) async {
    final library = await _open(tester, 'en');
    await tester.runAsync(() async {
      for (var i = 0; i < 14; i++) {
        await library.harness.addTracker(id: 'x$i');
      }
    });
    await library.settle();
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    final gesture = await tester.startGesture(library.centreOf('Reading'));
    await tester.pump(const Duration(milliseconds: 400));
    await gesture.moveTo(const Offset(195, 740));
    await library.settle(3000);
    expect(position.pixels, position.maxScrollExtent);
    await gesture.up();
    await library.settle();
    expect(library.rows.last, 'Reading');
    expect(tester.takeException(), isNull);
  });

  testWidgets('no motion: rows come and go at once', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final library = await _open(tester, 'en');
    await library.carry('Reading', 60);
    expect(library.rows, <String>['Physics', 'Reading', 'Sleep']);
    await library.swipe('Sleep', -1);
    expect(library.rows, <String>['Physics', 'Reading']);
    expect(tester.takeException(), isNull);
  });

  test('the controller counts names and days', () async {
    final harness = await DataHarness.open();
    final controller = LibraryController(harness.services);
    addTearDown(controller.dispose);
    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));

    await harness.addTracker();
    await settle();
    String nameOf(int n) => 'Tracker t #$n';
    await controller.duplicate('t', nameOf: nameOf);
    await settle();
    await controller.duplicate('t', nameOf: nameOf);
    await settle();
    expect(
      <String>[for (final t in controller.active) t.name],
      <String>['Tracker t', 'Tracker t #2', 'Tracker t #1'],
    );

    await controller.delete('t');
    await settle();
    expect(controller.daysLeft(controller.deleted.single), 30);
    harness.goTo(12);
    expect(controller.daysLeft(controller.deleted.single), 28);
  });

  test('a new order shows before it is stored, and stays', () async {
    final harness = await DataHarness.open();
    final controller = LibraryController(harness.services);
    addTearDown(controller.dispose);
    Future<void> settle() => Future<void>.delayed(const Duration(milliseconds: 30));
    final category = await harness.services.categoryService.create('Study');
    await harness.addTracker(id: 'a');
    await harness.addTracker(id: 'b');
    await settle();

    final seen = <String>[];
    controller.addListener(() {
      seen.add(controller.active.map((t) => '${t.id}${t.categoryId == null ? '' : '*'}').join());
    });
    final stored = controller.move('a', groupId: category.id);
    // Last in the new, empty category means last overall.
    expect(seen, <String>['ba*']);
    await stored;
    await settle();
    expect(seen.toSet(), <String>{'ba*'});
  });
}
