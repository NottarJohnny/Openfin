import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'src/app/openfin_tv_bootstrap.dart';
import 'src/app/tv_image_cache_configurator.dart';
import 'src/data/tv_flutter_secure_storage_key_value_store.dart';
import 'src/data/tv_loopback_bypass_http_overrides.dart';
import 'src/data/tv_shared_preferences_key_value_store.dart';

/// Composition entrypoint for `apps/openfin_tv` initializing platform stores,
/// loopback HTTP proxy bypass (`ADR-0013`), TV-bounded `ImageCache` limits,
/// pre-first-frame preference/flag hydration via [OpenfinTvBootstrap], and
/// mounting `OpenfinTvApp` with zero startup flash.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpOverrides.global = TvLoopbackBypassHttpOverrides();
  TvImageCacheConfigurator.configure();
  final SharedPreferences sharedPreferences =
      await SharedPreferences.getInstance();

  final ProviderScope rootScope = await OpenfinTvBootstrap.createRootScope(
    localKeyValueStore: TvSharedPreferencesKeyValueStore(
      sharedPreferences: sharedPreferences,
    ),
    secureKeyValueStore: const TvFlutterSecureStorageKeyValueStore(),
  );

  runApp(rootScope);
}
