// Plays Android's system back gesture through the platform channel.

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _send(WidgetTester tester, String method, [Object? arguments]) =>
    tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.backGesture.name,
      const StandardMethodCodec().encodeMethodCall(MethodCall(method, arguments)),
      (_) {},
    );

Map<String, Object?> _event(double progress, SwipeEdge edge) => <String, Object?>{
  'touchOffset': <double>[5 + progress * 380, 300],
  'progress': progress,
  'swipeEdge': edge.index,
};

/// The finger comes down at an [edge] of the screen.
Future<void> startBack(WidgetTester tester, {SwipeEdge edge = SwipeEdge.left}) async {
  await _send(tester, 'startBackGesture', _event(0, edge));
  await tester.pump();
}

/// The finger has gone [progress] of the way.
Future<void> moveBack(
  WidgetTester tester,
  double progress, {
  SwipeEdge edge = SwipeEdge.left,
}) async {
  await _send(tester, 'updateBackGestureProgress', _event(progress, edge));
  await tester.pump();
}

/// The finger lets go far enough for the system to go back.
Future<void> commitBack(WidgetTester tester) => _send(tester, 'commitBackGesture');

/// The finger lets go too early or turns round.
Future<void> cancelBack(WidgetTester tester) => _send(tester, 'cancelBackGesture');
