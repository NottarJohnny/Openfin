import 'package:material_ui/material_ui.dart';

/// Immutable pure-UI descriptor for a single Key Credit row rendered inside
/// `MediaDetailKeyCreditsBlockWidget` (for example `Director`, `Writers`,
/// `Studios`, or `Networks`).
@immutable
final class MediaDetailCreditRowData {
  /// Creates an immutable [MediaDetailCreditRowData].
  const MediaDetailCreditRowData({
    required this.label,
    required this.value,
    this.semanticsLabel,
  });

  /// Localized singular or plural credit role label (for example `Director` or
  /// `Scénaristes`).
  final String label;

  /// Pre-formatted comma-separated names (including any localized overflow
  /// suffix such as `+3 more` / `+3 autres`).
  final String value;

  /// Optional screen-reader announcement overriding the default
  /// `"{label}: {value}"` reading.
  final String? semanticsLabel;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaDetailCreditRowData &&
        other.label == label &&
        other.value == value &&
        other.semanticsLabel == semanticsLabel;
  }

  @override
  int get hashCode => Object.hash(label, value, semanticsLabel);

  @override
  String toString() {
    return 'MediaDetailCreditRowData('
        'label: $label, '
        'value: $value'
        ')';
  }
}
