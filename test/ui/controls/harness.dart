// Shared by the tests of lib/ui: mounts a control in the real app root, in
// either language, with recorded feedback.

import 'package:disciline/core/feedback/feedback_service.dart';
import 'package:disciline/core/motion/motion_policy.dart';
import 'package:disciline/core/settings/app_settings.dart';
import 'package:disciline/core/theme/app_colors.dart';
import 'package:flutter/material.dart' show Scaffold;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/test_app.dart';

/// The two languages every control is tested in.
const List<String> languages = <String>['en', 'ar'];

/// Pumps [child] centred on a black screen and returns the feedback played.
Future<RecordingFeedback> pumpControl(
  WidgetTester tester,
  Widget child, {
  String language = 'en',
  bool reducedMotion = false,
  double width = 358,
}) async {
  final feedback = RecordingFeedback();
  await pumpApp(
    tester,
    Scaffold(
      backgroundColor: AppColors.black,
      body: Center(
        child: SizedBox(
          width: width,
          child: Center(child: child),
        ),
      ),
    ),
    services: testServices(
      feedback: feedback,
      settings: AppSettings(
        languageCode: language,
        motion: reducedMotion ? MotionPreference.reduced : MotionPreference.system,
      ),
    ),
  );
  return feedback;
}

/// How often [token] was played.
extension CountTokens on RecordingFeedback {
  /// The number of times [token] appears.
  int count(FeedbackToken token) => played.where((t) => t == token).length;
}

/// Holds a value and rebuilds its child with it, as a screen would.
class Holder<T> extends StatefulWidget {
  /// Starts from [initial].
  const Holder({super.key, required this.initial, required this.builder});

  /// The first value.
  final T initial;

  /// Builds the control with the value and a setter.
  final Widget Function(T value, ValueChanged<T> set) builder;

  @override
  State<Holder<T>> createState() => HolderState<T>();
}

/// The state of a [Holder]; read [value] from a test.
class HolderState<T> extends State<Holder<T>> {
  /// The current value.
  late T value = widget.initial;

  /// Replaces the value.
  void set(T next) => setState(() => value = next);

  @override
  Widget build(BuildContext context) => widget.builder(value, set);
}

/// The value of the only [Holder] of [T] on screen.
T held<T>(WidgetTester tester) => tester.state<HolderState<T>>(find.byType(Holder<T>)).value;
