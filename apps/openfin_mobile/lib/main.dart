import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app/openfin_mobile_bootstrap.dart';
import 'src/data/flutter_secure_storage_key_value_store.dart';
import 'src/data/shared_preferences_key_value_store.dart';

/// Composition entrypoint initializing platform key-value stores, executing
/// pre-first-frame preference and feature-flag hydration via
/// [OpenfinMobileBootstrap], and mounting `OpenfinMobileApp` with zero startup
/// flash.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final SharedPreferences sharedPreferences =
      await SharedPreferences.getInstance();

  final ProviderScope rootScope = await OpenfinMobileBootstrap.createRootScope(
    localKeyValueStore: SharedPreferencesKeyValueStore(
      sharedPreferences: sharedPreferences,
    ),
    secureKeyValueStore: const FlutterSecureStorageKeyValueStore(),
  );

  runApp(rootScope);
}
