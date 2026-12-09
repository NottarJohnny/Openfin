import '../constants/component_slot_ids.dart';
import '../constants/component_variant_ids.dart';
import '../constants/feature_flag_ids.dart';
import '../models/components/component_slot_descriptor.dart';
import '../models/components/component_variant_descriptor.dart';
import 'component_registry.dart';

/// Canonical catalog factory building Openfin's default [ComponentRegistry].
///
/// Registers the built-in `media.carousel` component family with its two
/// Glassmorphism variants:
/// - **Classic Poster Rail (`2:3`)**: unconditional default fallback variant.
/// - **Spotlight Backdrop Carousel (`16:9`)**: cinematic variant gated by
///   [FeatureFlagIds.componentCarouselSpotlightBackdrop].
///
/// Future component families (such as `media.detail` in downstream issue #13)
/// append their slot and variant descriptors here or via composition-root
/// extensions without modifying any consumer code.
abstract final class DefaultComponentCatalog {
  /// Default registered component slot descriptors.
  static const List<ComponentSlotDescriptor> defaultSlots =
      <ComponentSlotDescriptor>[
        ComponentSlotDescriptor(
          slotId: ComponentSlotIds.mediaCarousel,
          titleKey: 'componentSlotMediaCarouselTitle',
          descriptionKey: 'componentSlotMediaCarouselDescription',
          displayOrder: 10,
        ),
      ];

  /// Default registered component variant descriptors.
  static const List<ComponentVariantDescriptor>
  defaultVariants = <ComponentVariantDescriptor>[
    ComponentVariantDescriptor(
      variantId: ComponentVariantIds.carouselClassicPosterRail,
      slotId: ComponentSlotIds.mediaCarousel,
      titleKey: 'componentVariantCarouselClassicPosterTitle',
      descriptionKey: 'componentVariantCarouselClassicPosterDescription',
      aspectRatioLabelKey: 'componentVariantCarouselClassicPosterRatioBadge',
      isDefault: true,
      displayOrder: 10,
    ),
    ComponentVariantDescriptor(
      variantId: ComponentVariantIds.carouselSpotlightBackdrop,
      slotId: ComponentSlotIds.mediaCarousel,
      titleKey: 'componentVariantCarouselSpotlightBackdropTitle',
      descriptionKey: 'componentVariantCarouselSpotlightBackdropDescription',
      aspectRatioLabelKey:
          'componentVariantCarouselSpotlightBackdropRatioBadge',
      isDefault: false,
      featureFlagId: FeatureFlagIds.componentCarouselSpotlightBackdrop,
      displayOrder: 20,
    ),
  ];

  /// Constructs a validated [ComponentRegistry] populated with Openfin's
  /// canonical built-in slots and variants, plus any optional
  /// [additionalSlots] and [additionalVariants] contributed at composition time.
  static ComponentRegistry buildRegistry({
    Iterable<ComponentSlotDescriptor> additionalSlots =
        const <ComponentSlotDescriptor>[],
    Iterable<ComponentVariantDescriptor> additionalVariants =
        const <ComponentVariantDescriptor>[],
  }) {
    return ComponentRegistry(
      slots: <ComponentSlotDescriptor>[...defaultSlots, ...additionalSlots],
      variants: <ComponentVariantDescriptor>[
        ...defaultVariants,
        ...additionalVariants,
      ],
    );
  }
}
