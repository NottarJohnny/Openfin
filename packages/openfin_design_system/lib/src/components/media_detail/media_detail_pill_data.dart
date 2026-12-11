import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_status_tone.dart';

/// Pure-UI descriptor for a single metadata or status pill displayed inside
/// Openfin's unified Media Detail view.
@immutable
final class MediaDetailPillData {
  /// Creates an immutable [MediaDetailPillData].
  const MediaDetailPillData({
    required this.label,
    this.icon,
    this.tone = GlassStatusTone.neutral,
  });

  /// Localized text rendered inside the pill.
  final String label;

  /// Optional compact leading icon.
  final IconData? icon;

  /// Semantic Glass tone applied to the pill surface and ink.
  final GlassStatusTone tone;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaDetailPillData &&
        other.label == label &&
        other.icon == icon &&
        other.tone == tone;
  }

  @override
  int get hashCode => Object.hash(label, icon, tone);
}
