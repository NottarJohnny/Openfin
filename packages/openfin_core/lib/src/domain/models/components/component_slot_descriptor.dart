import 'package:meta/meta.dart';

/// Immutable pure-Dart metadata describing an injectable UI component family
/// (slot) registered in `ComponentRegistry`.
///
/// Examples include `media.carousel` (Media Carousel) and future `media.detail`
/// (Movie & Series Detail View). All copy is referenced through localization
/// keys so `openfin_core` stays strictly UI- and locale-agnostic.
@immutable
final class ComponentSlotDescriptor {
  /// Creates an immutable [ComponentSlotDescriptor].
  const ComponentSlotDescriptor({
    required this.slotId,
    required this.titleKey,
    required this.descriptionKey,
    required this.displayOrder,
  });

  /// Unique typed identifier for this component slot (e.g., `media.carousel`).
  final String slotId;

  /// Localization key for the component family title shown in Settings.
  final String titleKey;

  /// Localization key for the component family description shown in Settings.
  final String descriptionKey;

  /// Canonical ascending display order used when listing component families in
  /// Settings → UI Components.
  final int displayOrder;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ComponentSlotDescriptor &&
        other.slotId == slotId &&
        other.titleKey == titleKey &&
        other.descriptionKey == descriptionKey &&
        other.displayOrder == displayOrder;
  }

  @override
  int get hashCode =>
      Object.hash(slotId, titleKey, descriptionKey, displayOrder);

  @override
  String toString() {
    return 'ComponentSlotDescriptor('
        'slotId: $slotId, '
        'titleKey: $titleKey, '
        'descriptionKey: $descriptionKey, '
        'displayOrder: $displayOrder'
        ')';
  }
}
