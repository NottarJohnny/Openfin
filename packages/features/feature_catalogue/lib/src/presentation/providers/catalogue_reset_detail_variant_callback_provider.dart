import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Overridable Riverpod provider supplying a one-tap recovery callback that
/// resets `ComponentSlotIds.mediaDetail` back to its built-in default variant
/// if a custom detail layout variant crashes inside
/// `ComponentVariantHostWidget`.
final Provider<VoidCallback?> catalogueResetDetailVariantCallbackProvider =
    Provider<VoidCallback?>((Ref ref) {
      return null;
    });
