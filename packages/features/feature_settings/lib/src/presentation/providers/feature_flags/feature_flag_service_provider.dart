import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../storage/local_key_value_store_provider.dart';
import 'feature_flag_definitions_provider.dart';
import 'openfin_app_platform_provider.dart';

/// Riverpod provider supplying the active [FeatureFlagService] configured with
/// [featureFlagDefinitionsProvider], [openfinAppPlatformProvider], and backed
/// by [localKeyValueStoreProvider].
final Provider<FeatureFlagService> featureFlagServiceProvider =
    Provider<FeatureFlagService>((Ref ref) {
      final List<FeatureFlagDefinition> definitions = ref.watch(
        featureFlagDefinitionsProvider,
      );
      final LocalKeyValueStore keyValueStore = ref.watch(
        localKeyValueStoreProvider,
      );
      final OpenfinAppPlatform activePlatform = ref.watch(
        openfinAppPlatformProvider,
      );
      return PersistentFeatureFlagService(
        definitions: definitions,
        keyValueStore: keyValueStore,
        activePlatform: activePlatform,
      );
    });
