import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Mutable Riverpod notifier allowing widget tests to hot-swap the active
/// `ComponentSlotIds.mediaCarousel` variant live at runtime.
final class TestCarouselVariantNotifier
    extends Notifier<ComponentVariantDescriptor> {
  @override
  ComponentVariantDescriptor build() {
    return DefaultComponentCatalog.buildRegistry().defaultVariantForSlot(
      ComponentSlotIds.mediaCarousel,
    );
  }

  /// Switches the active `MediaCarousel` variant live.
  void selectVariant(String variantId) {
    final ComponentRegistry registry = DefaultComponentCatalog.buildRegistry();
    final ComponentVariantDescriptor resolved = registry
        .variantsForSlot(ComponentSlotIds.mediaCarousel)
        .firstWhere(
          (ComponentVariantDescriptor candidate) =>
              candidate.variantId == variantId,
        );
    state = resolved;
  }
}
