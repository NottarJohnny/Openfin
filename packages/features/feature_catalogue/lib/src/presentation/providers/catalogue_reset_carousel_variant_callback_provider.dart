import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Overridable Riverpod provider supplying a one-tap recovery callback that
/// resets `ComponentSlotIds.mediaCarousel` back to its built-in default variant
/// if a non-default carousel variant crashes inside
/// `ComponentVariantHostWidget`.
final Provider<VoidCallback?> catalogueResetCarouselVariantCallbackProvider =
    Provider<VoidCallback?>((Ref ref) {
      return null;
    });
