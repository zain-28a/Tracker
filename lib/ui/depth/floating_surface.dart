import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Which floating thing asks for a material.
enum FloatingSurfaceKind {
  /// A sheet, standing on the bottom of the screen.
  sheet,

  /// A small card over the content.
  toast,
}

/// What a floating surface (a sheet, a toast) tells whoever paints it.
@immutable
class FloatingSurface {
  /// Describes a surface.
  const FloatingSurface({
    required this.kind,
    required this.borderRadius,
    this.presence = const AlwaysStoppedAnimation<double>(1),
    this.solidity = const AlwaysStoppedAnimation<double>(0),
  });

  /// What the surface is for.
  final FloatingSurfaceKind kind;

  /// The shape of the surface.
  final BorderRadius borderRadius;

  /// 0 when absent, 1 when fully there. Fade the paint with this (tint, rim,
  /// refraction); never put an `Opacity` around a backdrop filter.
  final ValueListenable<double> presence;

  /// 0 while the surface floats, 1 when it fills the screen, where glass
  /// should turn opaque.
  final ValueListenable<double> solidity;
}

/// Wraps [child] in a floating material. The app root supplies liquid glass.
typedef FloatingSurfaceBuilder = Widget Function(
  BuildContext context,
  FloatingSurface surface,
  Widget child,
);

/// Supplies the material of sheets and toasts to the widgets below it, so
/// that callers do not pass one each time. Place it above the navigator.
class FloatingSurfaceScope extends InheritedWidget {
  /// Provides [builder] to [child].
  const FloatingSurfaceScope({super.key, required this.builder, required super.child});

  /// The material.
  final FloatingSurfaceBuilder builder;

  /// The nearest material.
  static FloatingSurfaceBuilder of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FloatingSurfaceScope>();
    assert(scope != null, 'No FloatingSurfaceScope above this context.');
    return scope!.builder;
  }

  @override
  bool updateShouldNotify(FloatingSurfaceScope oldWidget) => builder != oldWidget.builder;
}
