import 'package:material_ui/material_ui.dart';

/// Pure-UI immutable payload driving `PlayerUpNextCardWidget`.
@immutable
final class PlayerHudUpNextData {
  /// Creates a [PlayerHudUpNextData].
  const PlayerHudUpNextData({
    required this.headingLabel,
    required this.episodeTitle,
    required this.countdownLabel,
    required this.playNowLabel,
    required this.cancelLabel,
    required this.onPlayNow,
    required this.onCancel,
    this.thumbnailUrl,
  });

  /// Localized heading label (for example *"Next Episode"*).
  final String headingLabel;

  /// Formatted next episode title (for example `S01E02 — The Next Chapter`).
  final String episodeTitle;

  /// Localized live countdown label (for example *"Playing in 8s"*).
  final String countdownLabel;

  /// Localized label for the **Play Now** primary button.
  final String playNowLabel;

  /// Localized label for the **Cancel** secondary button.
  final String cancelLabel;

  /// Optional HTTPS thumbnail URL for the next episode backdrop.
  final String? thumbnailUrl;

  /// Invoked when the user taps **Play Now**.
  final VoidCallback onPlayNow;

  /// Invoked when the user taps **Cancel** to dismiss auto-play.
  final VoidCallback onCancel;
}
