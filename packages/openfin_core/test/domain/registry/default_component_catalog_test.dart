import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('DefaultComponentCatalogTest', () {
    // Context: DefaultComponentCatalog builds Openfin's canonical ComponentRegistry without overrides.
    // Expected result: ComponentSlotIds.mediaDetail is registered and resolves ComponentVariantIds.detailStandardPoster as its unconditional default variant.
    test('buildRegistry_resolvesMediaDetailDefaultVariant', () {
      final ComponentRegistry registry =
          DefaultComponentCatalog.buildRegistry();

      final ComponentSlotDescriptor? mediaDetailSlot = registry.findSlotById(
        ComponentSlotIds.mediaDetail,
      );
      expect(mediaDetailSlot, isNotNull);
      expect(mediaDetailSlot?.titleKey, 'componentSlotMediaDetailTitle');

      final ComponentVariantDescriptor resolved = registry.resolveActiveVariant(
        slotId: ComponentSlotIds.mediaDetail,
        preferences: ComponentVariantPreferences.empty,
        effectiveFlags: const <String, bool>{},
      );

      expect(resolved.variantId, ComponentVariantIds.detailStandardPoster);
      expect(resolved.slotId, ComponentSlotIds.mediaDetail);
      expect(resolved.isDefault, isTrue);
      expect(resolved.featureFlagId, isNull);
    });

    // Context: DefaultComponentCatalog builds Openfin's canonical ComponentRegistry without overrides.
    // Expected result: ComponentSlotIds.videoPlayerHud is registered and resolves ComponentVariantIds.playerHudLiquidGlass as its unconditional default variant.
    test('buildRegistry_resolvesVideoPlayerHudDefaultVariant', () {
      final ComponentRegistry registry =
          DefaultComponentCatalog.buildRegistry();

      final ComponentSlotDescriptor? playerHudSlot = registry.findSlotById(
        ComponentSlotIds.videoPlayerHud,
      );
      expect(playerHudSlot, isNotNull);
      expect(playerHudSlot?.titleKey, 'componentSlotVideoPlayerHudTitle');

      final ComponentVariantDescriptor resolved = registry.resolveActiveVariant(
        slotId: ComponentSlotIds.videoPlayerHud,
        preferences: ComponentVariantPreferences.empty,
        effectiveFlags: const <String, bool>{},
      );

      expect(resolved.variantId, ComponentVariantIds.playerHudLiquidGlass);
      expect(resolved.slotId, ComponentSlotIds.videoPlayerHud);
      expect(resolved.isDefault, isTrue);
      expect(resolved.featureFlagId, isNull);
    });
  });
}
