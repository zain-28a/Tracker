import 'package:flutter/foundation.dart';

import 'health_connect_source.dart';
import 'health_source.dart';

/// Health Connect on Android; nothing elsewhere.
HealthSource platformHealthSource() =>
    defaultTargetPlatform == TargetPlatform.android ? HealthConnectSource() : const NoHealth();
