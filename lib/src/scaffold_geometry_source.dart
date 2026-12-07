import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// The part of a scaffold's geometry the navigation bar needs to build its
/// notch around the floating action button.
@immutable
class NotchGeometry {
  final Rect? floatingActionButtonArea;
  final double? bottomNavigationBarTop;

  const NotchGeometry({this.floatingActionButtonArea, this.bottomNavigationBarTop});
}

/// Gives access to the geometry of the scaffold that hosts the navigation bar.
///
/// The bar is usually placed into a [Scaffold] from `package:flutter/material.dart`,
/// whose geometry is read with [Scaffold.geometryOf]. Since Material moved to the
/// separate `material_ui` package, apps can also host it in a `Scaffold` from
/// there. That one is a different class, so [Scaffold.geometryOf] can't find it.
/// Such scaffolds are found through the `geometryNotifier` they expose to their
/// descendants, and their geometry is read by its field names, which are the
/// same as in [ScaffoldGeometry].
///
/// When the bar has no scaffold above it, it is drawn without a notch.
class ScaffoldGeometrySource {
  /// Notifies when the scaffold geometry changes, so the bar clip is rebuilt.
  final Listenable listenable;

  /// The context of the scaffold, used to locate the bar inside of it.
  final BuildContext? scaffoldContext;

  final NotchGeometry Function() _read;

  const ScaffoldGeometrySource._(this.listenable, this.scaffoldContext, this._read);

  /// Reads the current geometry.
  ///
  /// Like [ScaffoldGeometry], it may throw a [FlutterError] when read outside
  /// of the paint phase.
  NotchGeometry read() => _read();

  /// Finds the geometry of the scaffold that [context] is placed in.
  ///
  /// Makes [context] depend on that scaffold, so it should be called from
  /// [State.didChangeDependencies].
  static ScaffoldGeometrySource of(BuildContext context) {
    final materialScaffold = Scaffold.maybeOf(context);
    if (materialScaffold != null) {
      final geometry = Scaffold.geometryOf(context);
      return ScaffoldGeometrySource._(
        geometry,
        materialScaffold.context,
        () {
          final value = geometry.value;
          return NotchGeometry(
            floatingActionButtonArea: value.floatingActionButtonArea,
            bottomNavigationBarTop: value.bottomNavigationBarTop,
          );
        },
      );
    }

    return _ofOtherScaffold(context) ?? ScaffoldGeometrySource._(_noGeometry, null, () => const NotchGeometry());
  }

  static final _noGeometry = ValueNotifier<Object?>(null);

  static ScaffoldGeometrySource? _ofOtherScaffold(BuildContext context) {
    InheritedElement? scopeElement;
    ValueListenable<Object?>? geometry;

    context.visitAncestorElements((element) {
      if (element is! InheritedElement || element.widget is MediaQuery) {
        return true;
      }
      final notifier = _geometryNotifierOf(element.widget);
      if (notifier == null) {
        return true;
      }
      scopeElement = element;
      geometry = notifier;
      return false;
    });

    final scope = scopeElement;
    final listenable = geometry;
    if (scope == null || listenable == null) {
      return null;
    }

    context.dependOnInheritedElement(scope);

    return ScaffoldGeometrySource._(
      listenable,
      scope,
      () {
        final dynamic value = listenable.value;
        final Object? buttonArea;
        final Object? barTop;
        try {
          buttonArea = value.floatingActionButtonArea;
          barTop = value.bottomNavigationBarTop;
        } on NoSuchMethodError {
          return const NotchGeometry();
        }
        return NotchGeometry(
          floatingActionButtonArea: buttonArea is Rect ? buttonArea : null,
          bottomNavigationBarTop: barTop is double ? barTop : null,
        );
      },
    );
  }

  static ValueListenable<Object?>? _geometryNotifierOf(Widget widget) {
    try {
      final Object? notifier = (widget as dynamic).geometryNotifier;
      return notifier is ValueListenable<Object?> ? notifier : null;
    } on NoSuchMethodError {
      return null;
    }
  }
}
