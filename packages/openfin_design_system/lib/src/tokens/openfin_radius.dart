import 'package:material_ui/material_ui.dart';

/// Centralized corner-radius scalars and precomputed [BorderRadius] tokens for
/// Openfin's Liquid Glass surfaces and controls.
abstract final class OpenfinRadius {
  /// Extra-small radius scalar (`8dp`) for compact status badges and progress
  /// tracks.
  static const double extraSmallValue = 8.0;

  /// Small radius scalar (`12dp`) for chips, switches, and inline notices.
  static const double smallValue = 12.0;

  /// Medium radius scalar (`16dp`) for buttons, segmented pills, and banners.
  static const double mediumValue = 16.0;

  /// Large radius scalar (`20dp`) for Glass cards and hero headers.
  static const double largeValue = 20.0;

  /// Extra-large radius scalar (`24dp`) for prominent cards and dialogs.
  static const double extraLargeValue = 24.0;

  /// Floating Master/Detail Glass pane radius scalar (`28dp`).
  static const double paneValue = 28.0;

  /// Full pill radius scalar (`999dp`) for the Floating Glass Dock and capsule
  /// controls.
  static const double pillValue = 999.0;

  /// Extra-small rounded border (`8dp`).
  static const BorderRadius extraSmall = BorderRadius.all(
    Radius.circular(extraSmallValue),
  );

  /// Small rounded border (`12dp`).
  static const BorderRadius small = BorderRadius.all(
    Radius.circular(smallValue),
  );

  /// Medium rounded border (`16dp`).
  static const BorderRadius medium = BorderRadius.all(
    Radius.circular(mediumValue),
  );

  /// Large rounded border (`20dp`).
  static const BorderRadius large = BorderRadius.all(
    Radius.circular(largeValue),
  );

  /// Extra-large rounded border (`24dp`).
  static const BorderRadius extraLarge = BorderRadius.all(
    Radius.circular(extraLargeValue),
  );

  /// Floating Master-Detail Glass pane border (`28dp`).
  static const BorderRadius pane = BorderRadius.all(Radius.circular(paneValue));

  /// Capsule pill border (`999dp`) used for chips, segmented pills, and
  /// buttons.
  static const BorderRadius pill = BorderRadius.all(Radius.circular(pillValue));

  /// Floating Glass Dock outer capsule border (`999dp`).
  static const BorderRadius dock = pill;
}
