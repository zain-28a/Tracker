import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Whether a screen reader is in use.
///
/// Android sets `MediaQuery.accessibleNavigation` as soon as any accessibility
/// service reads the window, so a password manager is enough. There the device
/// is asked for touch exploration instead, which a screen reader turns on.
/// Where nothing answers, `accessibleNavigation` is what there is: on iOS it
/// means VoiceOver or Switch Control.
abstract final class ScreenReader {
  /// `touchExploration` returns a bool, and the device calls it on a change.
  static const MethodChannel channel = MethodChannel('disciline/accessibility');

  /// What the device last said, or `null` when it has not said.
  static final ValueNotifier<bool?> touchExploration = ValueNotifier<bool?>(null);

  /// Asks the device, and listens for changes.
  static Future<void> start() async {
    channel.setMethodCallHandler((call) async {
      if (call.method == 'touchExploration') touchExploration.value = call.arguments as bool?;
    });
    try {
      touchExploration.value = await channel.invokeMethod<bool>('touchExploration');
    } on MissingPluginException {
      // Not Android.
    }
  }
}

/// Builds with whether a screen reader is in use, and again when that changes.
class ScreenReaderBuilder extends StatelessWidget {
  /// Creates the builder.
  const ScreenReaderBuilder({super.key, required this.builder});

  /// Builds the content.
  final Widget Function(BuildContext context, bool isReading) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool?>(
    valueListenable: ScreenReader.touchExploration,
    builder: (context, exploring, _) =>
        builder(context, exploring ?? MediaQuery.accessibleNavigationOf(context)),
  );
}
