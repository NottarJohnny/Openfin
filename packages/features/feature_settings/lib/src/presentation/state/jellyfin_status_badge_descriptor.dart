import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Immutable presentation descriptor pairing a localized status badge [label],
/// semantic [tone], and leading [icon] for a Jellyfin connection state.
@immutable
final class JellyfinStatusBadgeDescriptor {
  /// Creates a [JellyfinStatusBadgeDescriptor].
  const JellyfinStatusBadgeDescriptor({
    required this.label,
    required this.tone,
    required this.icon,
  });

  /// Localized badge text displayed inside `GlassStatusBadgeWidget`.
  final String label;

  /// Semantic Glass tone coloring the status badge.
  final GlassStatusTone tone;

  /// Compact leading icon illustrating the connection state.
  final IconData icon;
}
