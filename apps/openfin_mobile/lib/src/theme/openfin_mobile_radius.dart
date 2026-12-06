import 'package:flutter/widgets.dart';

/// Centralized corner-radius tokens for `openfin_mobile` during Phase 1
/// bootstrap.
///
/// Centralizing radii prevents ad-hoc `BorderRadius.circular(...)` literals
/// inside widgets and prepares a clean migration into `openfin_design_system`.
abstract final class OpenfinMobileRadius {
  /// Small corner radius (`10dp`) for compact badges and status chips.
  static const double smallValue = 10.0;

  /// Medium corner radius (`14dp`) for buttons and inline callouts.
  static const double mediumValue = 14.0;

  /// Large corner radius (`20dp`) for primary surface cards.
  static const double largeValue = 20.0;

  /// Full pill corner radius (`999dp`) for circular swatches and pill badges.
  static const double pillValue = 999.0;

  /// Precomputed small [BorderRadius].
  static const BorderRadius small = BorderRadius.all(
    Radius.circular(smallValue),
  );

  /// Precomputed medium [BorderRadius].
  static const BorderRadius medium = BorderRadius.all(
    Radius.circular(mediumValue),
  );

  /// Precomputed large [BorderRadius].
  static const BorderRadius large = BorderRadius.all(
    Radius.circular(largeValue),
  );

  /// Precomputed pill [BorderRadius].
  static const BorderRadius pill = BorderRadius.all(Radius.circular(pillValue));
}
