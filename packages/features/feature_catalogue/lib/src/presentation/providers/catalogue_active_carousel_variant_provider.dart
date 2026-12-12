import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider bridging the active
/// [ComponentVariantDescriptor] for `ComponentSlotIds.mediaCarousel` into
/// `feature_catalogue` without horizontally importing `feature_settings`.
final Provider<ComponentVariantDescriptor>
catalogueActiveCarouselVariantProvider = Provider<ComponentVariantDescriptor>((
  Ref ref,
) {
  return DefaultComponentCatalog.buildRegistry().defaultVariantForSlot(
    ComponentSlotIds.mediaCarousel,
  );
});
