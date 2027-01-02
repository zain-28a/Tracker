import 'package:flutter/services.dart';

final RegExp _bareName = RegExp(r'^[\w.$]{1,80}$');

/// What kind of error this is, short enough to be shown and photographed:
/// codes and names of error classes, such as
/// `RATE_LIMIT_EXCEEDED · android.health.connect.HealthConnectException · 7`.
///
/// Messages are left out, since they may hold the user's data; one that is a
/// single bare name is a class name of our own plugins.
String errorDetail(Object error) {
  if (error is! PlatformException) return '${error.runtimeType}';
  final details = error.details;
  return <Object>[
    error.code,
    if (error.message case final message? when _bareName.hasMatch(message)) message,
    if (details is Map) ...<Object>[?details['exception'], ?details['healthConnectErrorCode']],
  ].join(' · ');
}
