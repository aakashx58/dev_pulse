import 'package:flutter/widgets.dart';

/// Descriptor for a host-provided custom tab inside the debug dashboard.
@immutable
class DebugCustomTab {
  /// Creates a custom dashboard tab with a non-empty [title] and [builder].
  const DebugCustomTab({required this.title, required this.builder, this.icon})
    : assert(title.length > 0, 'DebugCustomTab title must not be empty');

  /// Display label shown in the dashboard tab bar.
  final String title;

  /// Optional leading icon shown alongside [title] in the tab bar.
  final IconData? icon;

  /// Builder invoked to render the tab body when selected.
  final WidgetBuilder builder;
}
