import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('ComponentRegistryTest', () {
    const ComponentSlotDescriptor mediaCarouselSlot = ComponentSlotDescriptor(
      slotId: ComponentSlotIds.mediaCarousel,
      titleKey: 'componentSlotMediaCarouselTitle',
      descriptionKey: 'componentSlotMediaCarouselDescription',
      displayOrder: 10,
    );

    const ComponentVariantDescriptor classicPosterVariant =
        ComponentVariantDescriptor(
          variantId: ComponentVariantIds.carouselClassicPosterRail,
          slotId: ComponentSlotIds.mediaCarousel,
          titleKey: 'componentVariantCarouselClassicPosterTitle',
          descriptionKey: 'componentVariantCarouselClassicPosterDescription',
          aspectRatioLabelKey:
              'componentVariantCarouselClassicPosterRatioBadge',
          isDefault: true,
          displayOrder: 10,
        );

    const ComponentVariantDescriptor spotlightBackdropVariant =
        ComponentVariantDescriptor(
          variantId: ComponentVariantIds.carouselSpotlightBackdrop,
          slotId: ComponentSlotIds.mediaCarousel,
          titleKey: 'componentVariantCarouselSpotlightBackdropTitle',
          descriptionKey:
              'componentVariantCarouselSpotlightBackdropDescription',
          aspectRatioLabelKey:
              'componentVariantCarouselSpotlightBackdropRatioBadge',
          isDefault: false,
          featureFlagId: FeatureFlagIds.componentCarouselSpotlightBackdrop,
          displayOrder: 20,
        );

    // Context: Two ComponentSlotDescriptor entries share the same slotId during registry construction.
    // Expected result: Throws an ArgumentError to fail fast on duplicate slot registration.
    test('constructor_duplicateSlotId_throwsArgumentError', () {
      expect(
        () => ComponentRegistry(
          slots: const <ComponentSlotDescriptor>[
            mediaCarouselSlot,
            mediaCarouselSlot,
          ],
          variants: const <ComponentVariantDescriptor>[classicPosterVariant],
        ),
        throwsArgumentError,
      );
    });

    // Context: A registered component slot has only non-default variants and no default fallback.
    // Expected result: Throws an ArgumentError requiring exactly one default variant per slot.
    test('constructor_missingDefaultVariant_throwsArgumentError', () {
      expect(
        () => ComponentRegistry(
          slots: const <ComponentSlotDescriptor>[mediaCarouselSlot],
          variants: const <ComponentVariantDescriptor>[
            spotlightBackdropVariant,
          ],
        ),
        throwsArgumentError,
      );
    });

    // Context: A slot's default variant declares a featureFlagId instead of being unconditional.
    // Expected result: Throws an ArgumentError preventing flag-gated default variants.
    test('constructor_flagGatedDefaultVariant_throwsArgumentError', () {
      const ComponentVariantDescriptor invalidDefaultVariant =
          ComponentVariantDescriptor(
            variantId: 'carousel.invalid_default',
            slotId: ComponentSlotIds.mediaCarousel,
            titleKey: 'invalidTitle',
            descriptionKey: 'invalidDescription',
            aspectRatioLabelKey: 'invalidRatio',
            isDefault: true,
            featureFlagId: FeatureFlagIds.componentCarouselSpotlightBackdrop,
            displayOrder: 10,
          );

      expect(
        () => ComponentRegistry(
          slots: const <ComponentSlotDescriptor>[mediaCarouselSlot],
          variants: const <ComponentVariantDescriptor>[invalidDefaultVariant],
        ),
        throwsArgumentError,
      );
    });

    // Context: Preferences contain no persisted override for the media.carousel slot.
    // Expected result: resolveActiveVariant returns the slot's default Classic Poster Rail variant.
    test('resolveActiveVariant_noPersistedSelection_returnsDefaultVariant', () {
      final ComponentRegistry registry =
          DefaultComponentCatalog.buildRegistry();

      final ComponentVariantDescriptor resolved = registry.resolveActiveVariant(
        slotId: ComponentSlotIds.mediaCarousel,
        preferences: ComponentVariantPreferences.empty,
        effectiveFlags: const <String, bool>{
          FeatureFlagIds.settingsSectionComponentVariants: true,
          FeatureFlagIds.componentCarouselSpotlightBackdrop: true,
        },
      );

      expect(resolved.variantId, ComponentVariantIds.carouselClassicPosterRail);
      expect(resolved.isDefault, isTrue);
    });

    // Context: Preferences select Spotlight Backdrop and both master and variant flags are enabled.
    // Expected result: resolveActiveVariant returns the persisted Spotlight Backdrop variant.
    test(
      'resolveActiveVariant_validPersistedSelection_returnsSelectedVariant',
      () {
        final ComponentRegistry registry =
            DefaultComponentCatalog.buildRegistry();
        final ComponentVariantPreferences preferences =
            ComponentVariantPreferences.empty.withSlotSelection(
              slotId: ComponentSlotIds.mediaCarousel,
              variantId: ComponentVariantIds.carouselSpotlightBackdrop,
            );

        final ComponentVariantDescriptor resolved = registry
            .resolveActiveVariant(
              slotId: ComponentSlotIds.mediaCarousel,
              preferences: preferences,
              effectiveFlags: const <String, bool>{
                FeatureFlagIds.settingsSectionComponentVariants: true,
                FeatureFlagIds.componentCarouselSpotlightBackdrop: true,
              },
            );

        expect(
          resolved.variantId,
          ComponentVariantIds.carouselSpotlightBackdrop,
        );
        expect(resolved.isDefault, isFalse);
      },
    );

    // Context: Preferences contain a retired or unknown variant identifier for media.carousel.
    // Expected result: resolveActiveVariant silently falls back to the default variant without throwing.
    test(
      'resolveActiveVariant_unknownPersistedVariantId_fallsBackToDefault',
      () {
        final ComponentRegistry registry =
            DefaultComponentCatalog.buildRegistry();
        final ComponentVariantPreferences preferences =
            ComponentVariantPreferences.empty.withSlotSelection(
              slotId: ComponentSlotIds.mediaCarousel,
              variantId: 'carousel.retired_variant_v0',
            );

        final ComponentVariantDescriptor resolved = registry
            .resolveActiveVariant(
              slotId: ComponentSlotIds.mediaCarousel,
              preferences: preferences,
              effectiveFlags: const <String, bool>{
                FeatureFlagIds.settingsSectionComponentVariants: true,
                FeatureFlagIds.componentCarouselSpotlightBackdrop: true,
              },
            );

        expect(
          resolved.variantId,
          ComponentVariantIds.carouselClassicPosterRail,
        );
      },
    );

    // Context: Spotlight Backdrop is persisted, but its capability flag is toggled OFF live.
    // Expected result: resolveActiveVariant falls back to Classic Poster Rail without mutating preferences.
    test('resolveActiveVariant_variantFlagDisabled_fallsBackToDefault', () {
      final ComponentRegistry registry =
          DefaultComponentCatalog.buildRegistry();
      final ComponentVariantPreferences preferences =
          ComponentVariantPreferences.empty.withSlotSelection(
            slotId: ComponentSlotIds.mediaCarousel,
            variantId: ComponentVariantIds.carouselSpotlightBackdrop,
          );

      final ComponentVariantDescriptor resolved = registry.resolveActiveVariant(
        slotId: ComponentSlotIds.mediaCarousel,
        preferences: preferences,
        effectiveFlags: const <String, bool>{
          FeatureFlagIds.settingsSectionComponentVariants: true,
          FeatureFlagIds.componentCarouselSpotlightBackdrop: false,
        },
      );

      expect(resolved.variantId, ComponentVariantIds.carouselClassicPosterRail);
      expect(
        preferences.selectedVariantIdForSlot(ComponentSlotIds.mediaCarousel),
        ComponentVariantIds.carouselSpotlightBackdrop,
      );
    });

    // Context: Spotlight Backdrop is persisted and its flag is ON, but the master component customization flag is OFF.
    // Expected result: resolveActiveVariant forces the default variant while leaving preferences intact.
    test(
      'resolveActiveVariant_masterCustomizationFlagDisabled_fallsBackToDefault',
      () {
        final ComponentRegistry registry =
            DefaultComponentCatalog.buildRegistry();
        final ComponentVariantPreferences preferences =
            ComponentVariantPreferences.empty.withSlotSelection(
              slotId: ComponentSlotIds.mediaCarousel,
              variantId: ComponentVariantIds.carouselSpotlightBackdrop,
            );

        final ComponentVariantDescriptor resolved = registry
            .resolveActiveVariant(
              slotId: ComponentSlotIds.mediaCarousel,
              preferences: preferences,
              effectiveFlags: const <String, bool>{
                FeatureFlagIds.settingsSectionComponentVariants: false,
                FeatureFlagIds.componentCarouselSpotlightBackdrop: true,
              },
            );

        expect(
          resolved.variantId,
          ComponentVariantIds.carouselClassicPosterRail,
        );
        expect(
          preferences.selectedVariantIdForSlot(ComponentSlotIds.mediaCarousel),
          ComponentVariantIds.carouselSpotlightBackdrop,
        );
      },
    );

    // Context: Available variants are queried under enabled, variant-disabled, and master-disabled flag maps.
    // Expected result: Default variant is always present; non-default variants appear only when both flags are enabled.
    test(
      'resolveAvailableVariants_flagFiltering_excludesDisabledNonDefaultVariants',
      () {
        final ComponentRegistry registry =
            DefaultComponentCatalog.buildRegistry();

        final List<ComponentVariantDescriptor> allEnabled = registry
            .resolveAvailableVariants(
              slotId: ComponentSlotIds.mediaCarousel,
              effectiveFlags: const <String, bool>{
                FeatureFlagIds.settingsSectionComponentVariants: true,
                FeatureFlagIds.componentCarouselSpotlightBackdrop: true,
              },
            );
        final List<ComponentVariantDescriptor> spotlightDisabled = registry
            .resolveAvailableVariants(
              slotId: ComponentSlotIds.mediaCarousel,
              effectiveFlags: const <String, bool>{
                FeatureFlagIds.settingsSectionComponentVariants: true,
                FeatureFlagIds.componentCarouselSpotlightBackdrop: false,
              },
            );
        final List<ComponentVariantDescriptor> masterDisabled = registry
            .resolveAvailableVariants(
              slotId: ComponentSlotIds.mediaCarousel,
              effectiveFlags: const <String, bool>{
                FeatureFlagIds.settingsSectionComponentVariants: false,
                FeatureFlagIds.componentCarouselSpotlightBackdrop: true,
              },
            );

        expect(
          allEnabled.map((ComponentVariantDescriptor v) => v.variantId),
          <String>[
            ComponentVariantIds.carouselClassicPosterRail,
            ComponentVariantIds.carouselSpotlightBackdrop,
          ],
        );
        expect(
          spotlightDisabled.map((ComponentVariantDescriptor v) => v.variantId),
          <String>[ComponentVariantIds.carouselClassicPosterRail],
        );
        expect(
          masterDisabled.map((ComponentVariantDescriptor v) => v.variantId),
          <String>[ComponentVariantIds.carouselClassicPosterRail],
        );
      },
    );
  });
}
