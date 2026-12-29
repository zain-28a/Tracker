import 'package:flutter/widgets.dart';

import '../ui/navigation/app_page_route.dart';

/// Pushes a full-screen page. Every full page of the app goes through here: in
/// from the right, out to the right, and with the finger on the back gesture
/// (owner decision 51).
Future<T?> pushPage<T>(NavigatorState navigator, WidgetBuilder builder) =>
    navigator.push<T>(AppPageRoute<T>(builder: builder));
