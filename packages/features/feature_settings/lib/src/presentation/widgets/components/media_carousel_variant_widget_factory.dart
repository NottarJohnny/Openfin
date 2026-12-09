import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Pure presentation factory mapping a resolved `ComponentVariantIds`
/// identifier and shared [MediaCarouselContract] to its concrete Glass
/// `MediaCarousel` widget.
///
/// Unknown or unrecognized variant identifiers gracefully fall back to
/// [ClassicPosterRailCarouselWidget] so downstream callers never throw on
/// variant lookup.
abstract final class MediaCarouselVariantWidgetFactory {
  /// Instantiates the concrete carousel widget corresponding to [variantId]
  /// bound to [contract].
  static Widget create({
    required String variantId,
    required MediaCarouselContract contract,
  }) {
    return switch (variantId) {
      ComponentVariantIds.carouselSpotlightBackdrop =>
        SpotlightBackdropCarouselWidget(contract: contract),
      ComponentVariantIds.carouselClassicPosterRail =>
        ClassicPosterRailCarouselWidget(contract: contract),
      _ => ClassicPosterRailCarouselWidget(contract: contract),
    };
  }
}
