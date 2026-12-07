import 'package:feature_settings/feature_settings.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app/openfin_mobile_app.dart';
import 'src/data/shared_preferences_key_value_store.dart';
import 'src/module/mobile_module_catalog.dart';
import 'src/module/mobile_module_registry_provider.dart';

/// Composition entrypoint initializing `SharedPreferences`, constructing
/// Openfin Mobile's [ModuleRegistry], and launching [OpenfinMobileApp] inside a
/// Riverpod [ProviderScope].
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences sharedPreferences =
      await SharedPreferences.getInstance();
  final ModuleRegistry moduleRegistry = MobileModuleCatalog.buildRegistry();

  runApp(
    ProviderScope(
      overrides: [
        localKeyValueStoreProvider.overrideWithValue(
          SharedPreferencesKeyValueStore(sharedPreferences: sharedPreferences),
        ),
        mobileModuleRegistryProvider.overrideWithValue(moduleRegistry),
        featureFlagDefinitionsProvider.overrideWithValue(
          moduleRegistry.registeredFeatureFlags,
        ),
      ],
      child: const OpenfinMobileApp(),
    ),
  );
}
