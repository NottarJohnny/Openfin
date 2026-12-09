import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../module/settings_module_manifest.dart';

/// Riverpod provider supplying the full catalog of registered
/// [FeatureFlagDefinition]s managed by `FeatureFlagService`.
///
/// Defaults to `SettingsModuleManifest.buildDescriptor().featureFlags`; host
/// app shells override this provider with
/// `moduleRegistry.registeredFeatureFlags` so all registered modules and
/// sections appear automatically in Settings → Modules & Feature Flags.
final Provider<List<FeatureFlagDefinition>> featureFlagDefinitionsProvider =
    Provider<List<FeatureFlagDefinition>>((Ref ref) {
      return SettingsModuleManifest.buildDescriptor().featureFlags;
    });
