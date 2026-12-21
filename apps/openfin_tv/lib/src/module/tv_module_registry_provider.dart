import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import 'tv_module_catalog.dart';

/// Riverpod provider exposing `openfin_tv`'s registered [ModuleRegistry].
final Provider<ModuleRegistry> tvModuleRegistryProvider =
    Provider<ModuleRegistry>((Ref ref) => TvModuleCatalog.buildRegistry());
