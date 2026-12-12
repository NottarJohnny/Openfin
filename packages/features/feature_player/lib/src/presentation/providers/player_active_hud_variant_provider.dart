import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active
/// [ComponentVariantDescriptor] for `ComponentSlotIds.videoPlayerHud`.
///
/// Defaults to the built-in `ComponentVariantIds.playerHudLiquidGlass`
/// descriptor from [DefaultComponentCatalog].
final Provider<ComponentVariantDescriptor> playerActiveHudVariantProvider =
    Provider<ComponentVariantDescriptor>(
      (Ref ref) => DefaultComponentCatalog.defaultVariants.firstWhere(
        (ComponentVariantDescriptor variant) =>
            variant.variantId == ComponentVariantIds.playerHudLiquidGlass,
      ),
    );
