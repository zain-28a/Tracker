import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/motion/pressable.dart';
import 'package:disciline/core/theme/app_colors.dart';
import 'package:disciline/ui/controls/controls.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'harness.dart';

void main() {
  for (final language in languages) {
    group('[$language]', () {
      testWidgets('primary button plays press as the finger lands, then acts', (tester) async {
        var saved = 0;
        final feedback = await pumpControl(
          tester,
          PrimaryButton(label: 'Save', onPressed: () => saved++),
          language: language,
        );
        expect(tester.getSize(find.byType(PrimaryButton)), const Size(358, 52));
        final gesture = await tester.startGesture(tester.getCenter(find.text('Save')));
        expect(feedback.played, <FeedbackToken>[FeedbackToken.press]);
        expect(saved, 0);
        await gesture.up();
        await tester.pumpAndSettle();
        expect(saved, 1);
        expect(feedback.played, hasLength(1));
      });

      testWidgets('small buttons keep a 44 px target', (tester) async {
        await pumpControl(
          tester,
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              PrimaryButton.compact(label: 'Go', onPressed: () {}),
              GhostButton(label: 'No', compact: true, onPressed: () {}),
              IconCircleButton(
                icon: const GlyphIcon(Glyph.plus),
                semanticLabel: 'Add',
                onPressed: () {},
              ),
              AppChip(label: 'A', onPressed: () {}),
            ],
          ),
          language: language,
        );
        for (final element in find.byType(Pressable).evaluate()) {
          expect(element.size!.width, greaterThanOrEqualTo(44));
          expect(element.size!.height, greaterThanOrEqualTo(44));
        }
      });

      testWidgets('segments run left to right and the thumb slides', (tester) async {
        final feedback = await pumpControl(
          tester,
          Holder<int>(
            initial: 0,
            builder: (value, set) => SegmentedControl<int>(
              segments: const <Segment<int>>[
                Segment<int>(value: 0, label: 'Day'),
                Segment<int>(value: 1, label: 'Week'),
                Segment<int>(value: 2, label: 'Month'),
              ],
              selected: value,
              onChanged: set,
            ),
          ),
          language: language,
        );
        double x(String label) => tester.getCenter(find.text(label).last).dx;
        expect(x('Day'), lessThan(x('Week')));
        expect(x('Week'), lessThan(x('Month')));

        await tester.tap(find.text('Month').last);
        await tester.pump();
        expect(held<int>(tester), 2);
        expect(tester.hasRunningAnimations, isTrue);
        await tester.pumpAndSettle();
        expect(feedback.count(FeedbackToken.selection), 1);

        // The chosen one again: nothing to report.
        await tester.tap(find.text('Month').last);
        await tester.pumpAndSettle();
        expect(feedback.count(FeedbackToken.selection), 1);
      });

      testWidgets('dragging along the segments chooses each one it crosses', (tester) async {
        final feedback = await pumpControl(
          tester,
          Holder<int>(
            initial: 0,
            builder: (value, set) => SegmentedControl<int>(
              segments: <Segment<int>>[
                for (var i = 0; i < 3; i++) Segment<int>(value: i, label: 'S$i'),
              ],
              selected: value,
              onChanged: set,
            ),
          ),
          language: language,
        );
        final gesture = await tester.startGesture(tester.getCenter(find.text('S0').last));
        for (var i = 0; i < 24; i++) {
          await gesture.moveBy(const Offset(10, 0));
          await tester.pump(const Duration(milliseconds: 16));
        }
        await gesture.up();
        await tester.pumpAndSettle();
        expect(held<int>(tester), 2);
        expect(feedback.count(FeedbackToken.selection), 2);
      });

      testWidgets('toggle flips on tap and on drag, on is at the right', (tester) async {
        final feedback = await pumpControl(
          tester,
          Holder<bool>(
            initial: false,
            builder: (value, set) =>
                AppToggle(value: value, onChanged: set, semanticLabel: 'Sounds'),
          ),
          language: language,
        );
        await tester.tap(find.byType(AppToggle));
        await tester.pumpAndSettle();
        expect(held<bool>(tester), isTrue);
        expect(feedback.played, <FeedbackToken>[FeedbackToken.toggleOn]);

        await tester.drag(find.byType(AppToggle), const Offset(-60, 0));
        await tester.pumpAndSettle();
        expect(held<bool>(tester), isFalse);
        expect(feedback.played.last, FeedbackToken.toggleOff);

        // Pushed further the same way it stays off.
        await tester.drag(find.byType(AppToggle), const Offset(-60, 0));
        await tester.pumpAndSettle();
        expect(held<bool>(tester), isFalse);
        expect(feedback.played, hasLength(2));
      });

      testWidgets('row lays out along the reading direction, its track does not', (tester) async {
        await pumpControl(
          tester,
          const GroupedList(
            children: <Widget>[
              GroupedRow(title: 'One'),
              GroupedRow(
                leading: ColorDot(color: AppColors.ink),
                title: 'Two',
                value: '12',
                progress: RowProgress(value: 0.5, color: AppColors.ink),
              ),
            ],
          ),
          language: language,
        );
        final dot = tester.getCenter(find.byType(ColorDot)).dx;
        final value = tester.getCenter(find.text('12')).dx;
        expect(dot < value, language == 'en');
        // The fill starts at the left edge of the track.
        final track = find.descendant(
          of: find.byType(ProgressTrack),
          matching: find.byType(CustomPaint),
        );
        final width = tester.getSize(track).width;
        expect(
          tester.renderObject(track),
          paints..something((method, arguments) {
            if (method != #drawRRect) return false;
            final shape = arguments.first as RRect;
            return shape.left == 0 && (shape.width - width / 2).abs() < 0.01;
          }),
        );
      });

      testWidgets('swipe arms once past the threshold and runs on release', (tester) async {
        final ran = <String>[];
        final feedback = await pumpControl(
          tester,
          SwipeActionRow(
            startAction: SwipeAction(
              icon: (c) => GlyphIcon(Glyph.check, color: c),
              label: 'Done',
              onTriggered: () => ran.add('start'),
            ),
            endAction: SwipeAction(
              icon: (c) => GlyphIcon(Glyph.close, color: c),
              label: 'Delete',
              onTriggered: () => ran.add('end'),
            ),
            child: const GroupedRow(title: 'Row'),
          ),
          language: language,
        );
        Future<void> pull(List<double> steps) async {
          final gesture = await tester.startGesture(tester.getCenter(find.byType(SwipeActionRow)));
          for (final dx in steps) {
            await gesture.moveBy(Offset(dx, 0));
            await tester.pump(const Duration(milliseconds: 16));
          }
          await tester.pump(const Duration(milliseconds: 200));
          await gesture.up();
          await tester.pumpAndSettle();
        }

        await pull(<double>[20, 30]);
        expect(ran, isEmpty);
        expect(feedback.played, isEmpty);

        await pull(<double>[20, 60, 60, 10]);
        expect(ran, <String>[language == 'en' ? 'start' : 'end']);
        expect(feedback.played, <FeedbackToken>[FeedbackToken.thresholdArm]);

        feedback.played.clear();
        await pull(<double>[-20, -60, -60, 100]);
        expect(ran, hasLength(1));
        expect(feedback.played, <FeedbackToken>[
          FeedbackToken.thresholdArm,
          FeedbackToken.thresholdDisarm,
        ]);
      });
    });
  }

  testWidgets('a row that is removed slides out before its action runs', (tester) async {
    var deleted = 0;
    await pumpControl(
      tester,
      Holder<bool>(
        initial: true,
        builder: (shown, set) => shown
            ? SwipeActionRow(
                endAction: SwipeAction(
                  icon: (c) => GlyphIcon(Glyph.close, color: c),
                  label: 'Delete',
                  removesRow: true,
                  onTriggered: () {
                    deleted++;
                    set(false);
                  },
                ),
                child: const GroupedRow(title: 'Row'),
              )
            : const SizedBox(),
      ),
    );
    await tester.drag(find.text('Row'), const Offset(-200, 0));
    await tester.pump();
    expect(deleted, 0);
    await tester.pumpAndSettle();
    expect(deleted, 1);
    expect(find.text('Row'), findsNothing);
  });

  testWidgets('a row disposed while leaving still runs its action', (tester) async {
    var deleted = 0;
    await pumpControl(
      tester,
      SwipeActionRow(
        endAction: SwipeAction(
          icon: (c) => GlyphIcon(Glyph.close, color: c),
          label: 'Delete',
          removesRow: true,
          onTriggered: () => deleted++,
        ),
        child: const GroupedRow(title: 'Row'),
      ),
    );
    await tester.drag(find.text('Row'), const Offset(-200, 0));
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pumpWidget(const SizedBox());
    expect(deleted, 1);
  });

  testWidgets('stepper steps, repeats faster while held and stops at the limit', (tester) async {
    final feedback = await pumpControl(
      tester,
      Holder<num>(
        initial: 0,
        builder: (value, set) => ValueStepper(
          value: value,
          onChanged: set,
          max: 12,
          semanticLabel: 'Cups',
          decreaseLabel: 'Less',
          increaseLabel: 'More',
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    expect(held<num>(tester), 1);

    final gesture = await tester.startGesture(tester.getCenter(find.bySemanticsLabel('More')));
    await tester.pump(const Duration(milliseconds: 390));
    expect(held<num>(tester), 1, reason: 'the first repeat waits 400 ms');
    await tester.pump(const Duration(milliseconds: 20));
    expect(held<num>(tester), 2);
    await tester.pump(const Duration(milliseconds: 150));
    expect(held<num>(tester), 3);
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(held<num>(tester), 12);
    expect(feedback.count(FeedbackToken.tick), 12);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(held<num>(tester), 12, reason: 'the release of a hold adds nothing');

    await tester.tap(find.bySemanticsLabel('Less'));
    await tester.pumpAndSettle();
    expect(held<num>(tester), 11);
  });

  test('hold rhythm: 150, 100, 60, then 40 ms', () {
    expect(HoldRepeat.after(1).inMilliseconds, 150);
    expect(HoldRepeat.after(5).inMilliseconds, 100);
    expect(HoldRepeat.after(9).inMilliseconds, 60);
    expect(HoldRepeat.after(13).inMilliseconds, 40);
    expect(HoldRepeat.after(900).inMilliseconds, 40);
  });

  testWidgets('stepper keeps decimal steps clean', (tester) async {
    await pumpControl(
      tester,
      Holder<num>(
        initial: 0.1,
        builder: (value, set) => ValueStepper(
          value: value,
          step: 0.1,
          onChanged: set,
          semanticLabel: 'Litres',
          decreaseLabel: 'Less',
          increaseLabel: 'More',
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('More'));
    await tester.pumpAndSettle();
    expect(held<num>(tester), 0.3);
  });

  testWidgets('progress jumps to its end state with reduced motion', (tester) async {
    await pumpControl(
      tester,
      Holder<double>(
        initial: 0,
        builder: (value, set) => ProgressTrack(value: value, color: AppColors.ink),
      ),
      reducedMotion: true,
    );
    tester.state<HolderState<double>>(find.byType(Holder<double>)).set(0.8);
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('text field reports edits and shows its error', (tester) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    String? changed;
    await pumpControl(
      tester,
      TextFieldWell(
        semanticLabel: 'Name',
        controller: controller,
        hint: 'Water',
        maxLength: 5,
        errorText: 'Too long',
        onChanged: (v) => changed = v,
      ),
      language: 'ar',
    );
    expect(find.text('Water'), findsOneWidget);
    expect(find.text('Too long'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Reading');
    expect(changed, 'Readi');
    expect(tester.getSize(find.byType(TextFieldWell)).height, greaterThanOrEqualTo(52));
  });

  testWidgets('empty state offers its one action', (tester) async {
    var created = 0;
    await pumpControl(
      tester,
      EmptyState(message: 'Nothing yet.', actionLabel: 'Create', onAction: () => created++),
    );
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(created, 1);
  });

  testWidgets('controls describe themselves to assistive technology', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpControl(
      tester,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AppToggle(value: true, onChanged: (_) {}, semanticLabel: 'Sounds'),
          AppChip(label: 'Monday', selected: true, onPressed: () {}),
          ValueStepper(
            value: 3,
            onChanged: (_) {},
            semanticLabel: 'Cups',
            decreaseLabel: 'Less',
            increaseLabel: 'More',
          ),
          const ProgressTrack(value: 0.25, color: AppColors.ink, semanticLabel: 'Water'),
        ],
      ),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Sounds')),
      isSemantics(label: 'Sounds', isToggled: true, hasToggledState: true, hasTapAction: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Monday')),
      isSemantics(label: 'Monday', isSelected: true, isButton: true),
    );
    expect(
      tester.getSemantics(find.bySemanticsLabel('Cups')),
      isSemantics(
        label: 'Cups',
        value: '3',
        increasedValue: '4',
        decreasedValue: '2',
        hasIncreaseAction: true,
        hasDecreaseAction: true,
      ),
    );
    expect(tester.getSemantics(find.bySemanticsLabel('Water')).value, '25%');
    semantics.dispose();
  });

  testWidgets('keyboard activates a button once', (tester) async {
    var steps = 0;
    await pumpControl(
      tester,
      HoldPressable(
        onTrigger: () => steps++,
        commitOnDown: true,
        semanticLabel: 'Key',
        child: const SizedBox(width: 60, height: 60),
      ),
    );
    // A pointer press first: it must not swallow the key press after it.
    await tester.tap(find.byType(HoldPressable));
    await tester.pumpAndSettle();
    expect(steps, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(steps, 2);
  });
}
