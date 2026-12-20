import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app/openfin_image_cache_configurator.dart';
import 'src/app/openfin_mobile_bootstrap.dart';
import 'src/data/flutter_secure_storage_key_value_store.dart';
import 'src/data/loopback_bypass_http_overrides.dart';
import 'src/data/shared_preferences_key_value_store.dart';

/// Composition entrypoint initializing platform key-value stores, configuring
/// loopback HTTP proxy bypass and bounded `ImageCache` limits, executing
/// pre-first-frame preference and feature-flag hydration via
/// [OpenfinMobileBootstrap], and mounting `OpenfinMobileApp` with zero startup
/// flash.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = LoopbackBypassHttpOverrides();
  OpenfinImageCacheConfigurator.configure();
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
