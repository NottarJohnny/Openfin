import 'package:meta/meta.dart';

/// Immutable pure-Dart metadata describing a selectable visual variant
/// belonging to a registered `ComponentSlotDescriptor`.
///
/// Each component slot MUST register exactly one default variant
/// (`isDefault: true`) with `featureFlagId: null` so the injection engine can
/// always guarantee a deterministic, non-failing fallback.
@immutable
final class ComponentVariantDescriptor {
  /// Creates an immutable [ComponentVariantDescriptor].
  const ComponentVariantDescriptor({
    required this.variantId,
    required this.slotId,
    required this.titleKey,
    required this.descriptionKey,
    required this.aspectRatioLabelKey,
    required this.isDefault,
    required this.displayOrder,
    this.featureFlagId,
  });

  /// Globally unique typed variant identifier (e.g.,
  /// `carousel.classic_poster_rail`).
  final String variantId;

  /// Identifier of the parent component slot (e.g., `media.carousel`).
  final String slotId;

  /// Localization key for the variant's user-facing title.
  final String titleKey;

  /// Localization key for the variant's user-facing description.
  final String descriptionKey;

  /// Localization key for the short layout / aspect-ratio pill label (e.g.,
  /// `2:3 Poster` or `16:9 Backdrop`).
  final String aspectRatioLabelKey;

  /// Whether this variant is the canonical default fallback for [slotId].
  final bool isDefault;

  /// Optional feature flag identifier gating runtime availability of this
  /// variant. Must be `null` when [isDefault] is `true`.
  final String? featureFlagId;

  /// Canonical ascending display order within the parent slot's variant list.
  final int displayOrder;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ComponentVariantDescriptor &&
        other.variantId == variantId &&
        other.slotId == slotId &&
        other.titleKey == titleKey &&
        other.descriptionKey == descriptionKey &&
        other.aspectRatioLabelKey == aspectRatioLabelKey &&
        other.isDefault == isDefault &&
        other.featureFlagId == featureFlagId &&
        other.displayOrder == displayOrder;
  }

  @override
  int get hashCode => Object.hash(
    variantId,
    slotId,
    titleKey,
    descriptionKey,
    aspectRatioLabelKey,
    isDefault,
    featureFlagId,
    displayOrder,
  );

  @override
  String toString() {
    return 'ComponentVariantDescriptor('
        'variantId: $variantId, '
        'slotId: $slotId, '
        'titleKey: $titleKey, '
        'aspectRatioLabelKey: $aspectRatioLabelKey, '
        'isDefault: $isDefault, '
        'featureFlagId: $featureFlagId, '
        'displayOrder: $displayOrder'
        ')';
  }
}
