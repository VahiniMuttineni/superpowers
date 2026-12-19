import 'package:flutter/widgets.dart';

import '../config/app_dependencies.dart';

/// Bootstrap integration contract between Member 1 (`main.dart`) and
/// Member 4's application shell (`lib/navigation/`).
///
/// Member 1 constructs [AppDependencies] in `main.dart` and invokes this
/// builder without importing Member 4's internal navigation or feature screens.
typedef AppShellBuilder = Widget Function(AppDependencies dependencies);

/// Inherited scope exposing [AppDependencies] to Member 4's navigation shell
/// and feature modules without introducing external state-management packages.
class AppDependenciesScope extends InheritedWidget {
  const AppDependenciesScope({
    super.key,
    required this.dependencies,
    required super.child,
  });

  final AppDependencies dependencies;

  /// Retrieves the nearest [AppDependencies] from the widget tree.
  static AppDependencies of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppDependenciesScope>();
    assert(
      scope != null,
      'No AppDependenciesScope found in context. Wrap the app shell with '
      'AppDependenciesScope in main.dart (or in widget tests).',
    );
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(AppDependenciesScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}
