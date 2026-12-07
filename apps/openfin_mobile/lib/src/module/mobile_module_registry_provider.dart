import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import 'mobile_module_catalog.dart';

/// Riverpod provider exposing `openfin_mobile`'s central [ModuleRegistry].
final Provider<ModuleRegistry> mobileModuleRegistryProvider =
    Provider<ModuleRegistry>((Ref ref) {
      return MobileModuleCatalog.buildRegistry();
    });
