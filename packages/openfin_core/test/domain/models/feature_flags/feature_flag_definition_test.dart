import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('FeatureFlagDefinitionTest', () {
    // Context: A native-only flag sets defaultEnabled=false with a platformDefaultOverrides entry enabling OpenfinAppPlatform.tv.
    // Expected result: resolveDefaultEnabled returns true for tv and false for mobile/desktop.
    test(
      'resolveDefaultEnabled_withPlatformOverride_returnsOverrideForTargetPlatform',
      () {
        final FeatureFlagDefinition definition = FeatureFlagDefinition(
          id: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
          scope: FeatureFlagScope.capability,
          lifecycle: FeatureFlagLifecycle.permanent,
          defaultEnabled: false,
          titleKey: 'flagCapabilityOnboardingPhoneCompanionTitle',
          descriptionKey: 'flagCapabilityOnboardingPhoneCompanionDescription',
          supportedPlatforms: OpenfinAppPlatform.nativeOnly,
          platformDefaultOverrides: const <OpenfinAppPlatform, bool>{
            OpenfinAppPlatform.tv: true,
          },
        );

        expect(definition.resolveDefaultEnabled(OpenfinAppPlatform.tv), isTrue);
        expect(
          definition.resolveDefaultEnabled(OpenfinAppPlatform.mobile),
          isFalse,
        );
        expect(
          definition.resolveDefaultEnabled(OpenfinAppPlatform.desktop),
          isFalse,
        );
      },
    );

    // Context: A flag declares no platformDefaultOverrides for the queried supported platforms.
    // Expected result: resolveDefaultEnabled falls back cleanly to defaultEnabled across all supported platforms.
    test('resolveDefaultEnabled_withoutOverride_fallsBackToDefaultEnabled', () {
      final FeatureFlagDefinition enabledByDefault = FeatureFlagDefinition(
        id: FeatureFlagIds.capabilityJellyfinQuickConnect,
        scope: FeatureFlagScope.capability,
        lifecycle: FeatureFlagLifecycle.permanent,
        defaultEnabled: true,
        titleKey: 'flagCapabilityJellyfinQuickConnectTitle',
        descriptionKey: 'flagCapabilityJellyfinQuickConnectDescription',
      );
      final FeatureFlagDefinition disabledByDefault = FeatureFlagDefinition(
        id: FeatureFlagIds.sectionSettingsGlassGallery,
        scope: FeatureFlagScope.section,
        lifecycle: FeatureFlagLifecycle.experimental,
        defaultEnabled: false,
        titleKey: 'galleryTitle',
        descriptionKey: 'galleryDesc',
      );

      for (final OpenfinAppPlatform platform in OpenfinAppPlatform.values) {
        expect(enabledByDefault.resolveDefaultEnabled(platform), isTrue);
        expect(disabledByDefault.resolveDefaultEnabled(platform), isFalse);
      }
    });

    // Context: A native-only flag is evaluated on OpenfinAppPlatform.web even when defaultEnabled or overrides specify true.
    // Expected result: resolveDefaultEnabled returns false whenever the target platform is outside supportedPlatforms.
    test('resolveDefaultEnabled_unsupportedPlatform_returnsFalse', () {
      final FeatureFlagDefinition definition = FeatureFlagDefinition(
        id: FeatureFlagIds.capabilityOnboardingPhoneCompanion,
        scope: FeatureFlagScope.capability,
        lifecycle: FeatureFlagLifecycle.permanent,
        defaultEnabled: true,
        titleKey: 'flagCapabilityOnboardingPhoneCompanionTitle',
        descriptionKey: 'flagCapabilityOnboardingPhoneCompanionDescription',
        supportedPlatforms: OpenfinAppPlatform.nativeOnly,
        platformDefaultOverrides: const <OpenfinAppPlatform, bool>{
          OpenfinAppPlatform.web: true,
        },
      );

      expect(definition.supportsPlatform(OpenfinAppPlatform.web), isFalse);
      expect(definition.resolveDefaultEnabled(OpenfinAppPlatform.web), isFalse);
      expect(definition.resolveDefaultEnabled(OpenfinAppPlatform.tv), isTrue);
    });
  });
}
