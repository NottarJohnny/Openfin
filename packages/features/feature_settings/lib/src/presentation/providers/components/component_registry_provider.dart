import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying the active [ComponentRegistry] indexing all
/// customizable UI component slots and their registered visual variants.
///
/// Defaults to [DefaultComponentCatalog.buildRegistry] and can be overridden at
/// the app composition root when future feature modules contribute additional
/// component families (such as `media.detail` in #13).
final Provider<ComponentRegistry> componentRegistryProvider =
    Provider<ComponentRegistry>((Ref ref) {
      return DefaultComponentCatalog.buildRegistry();
    });
