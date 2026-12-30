import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'app/bootstrap.dart';
import 'core/theme/app_theme.dart';
import 'features/intro/first_launch.dart';

Future<void> main() async {
  // Errors may quote what the user wrote: a released app tells the device's log nothing.
  if (kReleaseMode) debugPrint = (message, {wrapWidth}) {};
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(AppTheme.overlayStyle);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  final services = await bootstrap();
  runApp(DiscilineApp(services: services, showIntro: await needsIntro(services)));
}
