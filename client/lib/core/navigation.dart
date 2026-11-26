import 'package:flutter/widgets.dart';

/// Indices of the shell destinations. Pages use these to jump between
/// sections without owning the sidebar.
abstract final class ShellDestinations {
  static const dashboard = 0;
  static const patients = 1;
  static const sessions = 2;
  static const finance = 3;
  static const reports = 4;
  static const backup = 5;
  static const settings = 6;
}

/// Exposes shell navigation to the page that is currently showing.
class ShellScope extends InheritedWidget {
  const ShellScope({super.key, required this.goTo, required super.child});

  final ValueChanged<int> goTo;

  static ShellScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<ShellScope>();
  }

  @override
  bool updateShouldNotify(ShellScope oldWidget) => goTo != oldWidget.goTo;
}
