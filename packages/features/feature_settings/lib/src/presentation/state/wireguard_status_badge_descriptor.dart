import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Immutable presentation descriptor mapping the active network transport mode
/// and WireGuard tunnel status to localized badge copy, contextual summary
/// text, semantic [GlassStatusTone], and leading icon.
@immutable
final class WireguardStatusBadgeDescriptor {
  /// Creates a [WireguardStatusBadgeDescriptor].
  const WireguardStatusBadgeDescriptor({
    required this.label,
    required this.summaryText,
    required this.tone,
    required this.icon,
  });

  /// Short localized status pill label.
  final String label;

  /// Localized one-line contextual summary for active transport banners.
  final String summaryText;

  /// Semantic status color tone.
  final GlassStatusTone tone;

  /// Leading icon displayed in badges and banners.
  final IconData icon;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is WireguardStatusBadgeDescriptor &&
        other.label == label &&
        other.summaryText == summaryText &&
        other.tone == tone &&
        other.icon == icon;
  }

  @override
  int get hashCode => Object.hash(label, summaryText, tone, icon);
}
