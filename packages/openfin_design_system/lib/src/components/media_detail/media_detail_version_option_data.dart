import 'package:material_ui/material_ui.dart';

/// Pure-UI descriptor for a single selectable physical media version displayed
/// inside `MediaDetailVersionSelectorWidget` and
/// `MediaDetailVersionPickerDialogWidget`.
@immutable
final class MediaDetailVersionOptionData {
  /// Creates an immutable [MediaDetailVersionOptionData].
  const MediaDetailVersionOptionData({
    required this.id,
    required this.label,
    this.subtitle,
  });

  /// Stable media source identifier returned to the caller on selection.
  final String id;

  /// Human-readable primary version title.
  final String label;

  /// Optional concise technical metadata summary (resolution, HDR, codec,
  /// container, bitrate, file size).
  final String? subtitle;
}
