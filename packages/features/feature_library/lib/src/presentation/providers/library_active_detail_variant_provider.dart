import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider bridging the active
/// [ComponentVariantDescriptor] for `ComponentSlotIds.mediaDetail` into
/// `feature_library` without horizontally importing `feature_settings`.
///
/// Defaults to the canonical `ComponentVariantIds.detailStandardPoster`
/// descriptor and is overridden by the app shell composition root.
final Provider<ComponentVariantDescriptor> libraryActiveDetailVariantProvider =
    Provider<ComponentVariantDescriptor>((Ref ref) {
      return DefaultComponentCatalog.buildRegistry().defaultVariantForSlot(
        ComponentSlotIds.mediaDetail,
      );
    });
