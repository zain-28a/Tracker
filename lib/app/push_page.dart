import 'package:flutter/material.dart' show MaterialPageRoute;
import 'package:flutter/widgets.dart';

/// Pushes a full-screen page. Every full page of tasks, appointments and the
/// settings goes through here, so the way pages come and go is decided in this
/// one place.
Future<T?> pushPage<T>(NavigatorState navigator, WidgetBuilder builder) =>
    navigator.push<T>(MaterialPageRoute<T>(builder: builder));
