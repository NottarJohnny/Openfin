import 'package:meta/meta.dart';

/// Immutable pair of formatted primary title and optional technical metadata
/// subtitle produced by `JellyfinMediaSourceLabelFormatter`.
///
/// Used consistently across the pre-launch Media Detail version picker and the
/// in-player Quality & Version popover so identical media sources render with
/// matching labels in every surface.
@immutable
final class JellyfinMediaSourceFormattedLabel {
  /// Creates an immutable [JellyfinMediaSourceFormattedLabel].
  const JellyfinMediaSourceFormattedLabel({required this.title, this.subtitle});

  /// Human-readable version title (source name or localized fallback).
  final String title;

  /// Optional concise technical metadata summary (for example
  /// `4K · HDR10 · HEVC · MKV · 42.5 Mbps · 18.4 GB`), or `null` when no
  /// technical fields are available.
  final String? subtitle;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is JellyfinMediaSourceFormattedLabel &&
        other.title == title &&
        other.subtitle == subtitle;
  }

  @override
  int get hashCode => Object.hash(title, subtitle);

  @override
  String toString() {
    return 'JellyfinMediaSourceFormattedLabel('
        'title: $title, '
        'subtitle: $subtitle'
        ')';
  }
}
