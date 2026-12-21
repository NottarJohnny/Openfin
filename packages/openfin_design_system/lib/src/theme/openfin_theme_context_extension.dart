import 'package:material_ui/material_ui.dart';

import '../layout/adaptive_detail_presentation_mode.dart';
import '../layout/glass_dock_inset_scope.dart';
import '../layout/openfin_layout_scope.dart';
import '../tokens/openfin_breakpoint.dart';
import '../tokens/openfin_form_factor.dart';
import 'openfin_glass_theme_extension.dart';
import 'openfin_theme_builder.dart';
import 'openfin_theme_configuration.dart';

/// Ergonomic [BuildContext] accessors for Openfin's Glass theme tokens,
/// centralized breakpoints, accessibility flags, and floating dock insets.
extension OpenfinThemeContextExtension on BuildContext {
  /// Returns the active [OpenfinGlassThemeExtension] from [ThemeData], falling
  /// back safely to default tokens matching the current [Theme.brightness] if
  /// a widget is tested in isolation outside `OpenfinThemeBuilder`.
  OpenfinGlassThemeExtension get openfinGlassTheme {
    final ThemeData currentTheme = Theme.of(this);
    final OpenfinGlassThemeExtension? themeExtension = currentTheme
        .extension<OpenfinGlassThemeExtension>();
    if (themeExtension != null) {
      return themeExtension;
    }
    return OpenfinThemeBuilder.buildGlassExtension(
      configuration: OpenfinThemeConfiguration.defaultConfiguration,
      brightness: currentTheme.brightness,
    );
  }

  /// Returns the active [OpenfinBreakpoint] classified from the current
  /// viewport width.
  OpenfinBreakpoint get openfinBreakpoint {
    final double viewportWidth = MediaQuery.sizeOf(this).width;
    return OpenfinBreakpoint.fromWidth(viewportWidth);
  }

  /// Returns `true` when the active viewport qualifies for side-by-side
  /// Master-Detail panes (landscape orientation with width `>= 600dp`).
  bool get isOpenfinSplitLayout {
    final Size viewportSize = MediaQuery.sizeOf(this);
    return OpenfinBreakpoint.isSplitLayoutForViewport(
      viewportWidth: viewportSize.width,
      viewportHeight: viewportSize.height,
    );
  }

  /// Returns `true` when the host OS high-contrast / reduced-transparency
  /// accessibility setting is enabled.
  bool get isOsHighContrastActive => MediaQuery.highContrastOf(this);

  /// Returns `true` when either the user's explicit Reduced Transparency
  /// preference OR the host OS high-contrast accessibility flag is active.
  ///
  /// When `true`, `GlassSurfaceWidget` omits `BackdropFilter` globally (`0`
  /// blur) and renders calibrated high-contrast opaque frosted surfaces.
  bool get isReducedTransparencyActive =>
      openfinGlassTheme.isReducedTransparencyEnabled || isOsHighContrastActive;

  /// Returns `true` when the host OS requests reduced motion animations.
  bool get isReducedMotionActive => MediaQuery.disableAnimationsOf(this);

  /// Returns the bottom clearance (in logical pixels) required for scrollable
  /// content to clear `FloatingGlassDockWidget`.
  double get openfinDockBottomInset => GlassDockInsetScope.of(this);

  /// Returns the active UI [OpenfinFormFactor] published by
  /// [OpenfinLayoutScope] (`touch` by default).
  OpenfinFormFactor get openfinFormFactor =>
      OpenfinLayoutScope.formFactorOf(this);

  /// Returns `true` when running inside the 10-foot television form factor
  /// (`apps/openfin_tv`).
  bool get isTvFormFactor => openfinFormFactor == OpenfinFormFactor.tv;

  /// Returns the default [AdaptiveDetailPresentationMode] configured by
  /// [OpenfinLayoutScope] for media browse screens.
  AdaptiveDetailPresentationMode get openfinDefaultMediaDetailMode =>
      OpenfinLayoutScope.defaultMediaDetailModeOf(this);
}
