import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('ModuleRegistryTest', () {
    OpenfinModuleDescriptor buildSettingsModule({
      List<OpenfinSectionDescriptor> sections =
          const <OpenfinSectionDescriptor>[],
      List<FeatureFlagDefinition> extraFlags = const <FeatureFlagDefinition>[],
    }) {
      return OpenfinModuleDescriptor(
        id: ModuleIds.settings,
        version: '0.1.0',
        featureFlagId: FeatureFlagIds.moduleSettings,
        routePath: OpenfinRoutePaths.settings,
        isCoreRequired: true,
        dockDestination: const DockDestinationDescriptor(
          iconKey: 'settings',
          labelKey: 'dockDestinationSettings',
          displayOrder: 40,
        ),
        featureFlags: <FeatureFlagDefinition>[
          FeatureFlagDefinition(
            id: FeatureFlagIds.moduleSettings,
            scope: FeatureFlagScope.module,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
            titleKey: 'settings',
            descriptionKey: 'settingsDesc',
            isCoreRequired: true,
          ),
          ...extraFlags,
        ],
        sections: sections,
      );
    }

    OpenfinModuleDescriptor buildMediaModule({
      required String id,
      required String flagId,
      required String routePath,
      required int displayOrder,
      DockDestinationDescriptor? dockDestination,
      bool includeDock = true,
    }) {
      return OpenfinModuleDescriptor(
        id: id,
        version: '0.1.0',
        featureFlagId: flagId,
        routePath: routePath,
        dockDestination: includeDock
            ? (dockDestination ??
                  DockDestinationDescriptor(
                    iconKey: id,
                    labelKey: id,
                    displayOrder: displayOrder,
                  ))
            : null,
        featureFlags: <FeatureFlagDefinition>[
          FeatureFlagDefinition(
            id: flagId,
            scope: FeatureFlagScope.module,
            lifecycle: FeatureFlagLifecycle.permanent,
            defaultEnabled: true,
            titleKey: id,
            descriptionKey: '${id}Desc',
          ),
        ],
      );
    }

    // Context: Modules are registered out of canonical display order and include a headless module without a dock destination.
    // Expected result: resolveActiveDockModules returns only enabled dock modules sorted by ascending displayOrder with stable ID tie-breaking.
    test(
      'resolveActiveDockModules_outOfOrderModules_returnsCanonicalOrder',
      () {
        final ModuleRegistry registry = ModuleRegistry(
          modules: <OpenfinModuleDescriptor>[
            buildSettingsModule(),
            buildMediaModule(
              id: ModuleIds.series,
              flagId: FeatureFlagIds.moduleSeries,
              routePath: OpenfinRoutePaths.series,
              displayOrder: 30,
            ),
            buildMediaModule(
              id: ModuleIds.catalogue,
              flagId: FeatureFlagIds.moduleCatalogue,
              routePath: OpenfinRoutePaths.catalogue,
              displayOrder: 10,
            ),
            buildMediaModule(
              id: ModuleIds.movies,
              flagId: FeatureFlagIds.moduleMovies,
              routePath: OpenfinRoutePaths.movies,
              displayOrder: 20,
            ),
            buildMediaModule(
              id: 'headless_sync',
              flagId: 'module.headless_sync',
              routePath: '/sync',
              displayOrder: 5,
              includeDock: false,
            ),
          ],
        );

        final List<OpenfinModuleDescriptor> activeDock = registry
            .resolveActiveDockModules(
              effectiveFlags: const <String, bool>{
                FeatureFlagIds.moduleCatalogue: true,
                FeatureFlagIds.moduleMovies: false,
                FeatureFlagIds.moduleSeries: true,
                FeatureFlagIds.moduleSettings: false,
                'module.headless_sync': true,
              },
            );

        expect(
          activeDock
              .map((OpenfinModuleDescriptor module) => module.id)
              .toList(),
          <String>[ModuleIds.catalogue, ModuleIds.series, ModuleIds.settings],
        );
      },
    );

    // Context: Two modules share the same module ID during registry construction.
    // Expected result: Throws an ArgumentError immediately to fail fast on misconfiguration.
    test('constructor_duplicateModuleId_throwsArgumentError', () {
      expect(
        () => ModuleRegistry(
          modules: <OpenfinModuleDescriptor>[
            buildMediaModule(
              id: ModuleIds.movies,
              flagId: FeatureFlagIds.moduleMovies,
              routePath: OpenfinRoutePaths.movies,
              displayOrder: 20,
            ),
            buildMediaModule(
              id: ModuleIds.movies,
              flagId: FeatureFlagIds.moduleSeries,
              routePath: OpenfinRoutePaths.series,
              displayOrder: 30,
            ),
          ],
        ),
        throwsArgumentError,
      );
    });

    // Context: Two modules declare the same feature flag ID or the same section ID.
    // Expected result: Throws an ArgumentError for duplicate flag IDs and duplicate section IDs.
    test('constructor_duplicateFlagOrSectionId_throwsArgumentError', () {
      expect(
        () => ModuleRegistry(
          modules: <OpenfinModuleDescriptor>[
            buildMediaModule(
              id: ModuleIds.movies,
              flagId: FeatureFlagIds.moduleMovies,
              routePath: OpenfinRoutePaths.movies,
              displayOrder: 20,
            ),
            buildMediaModule(
              id: ModuleIds.series,
              flagId: FeatureFlagIds.moduleMovies,
              routePath: OpenfinRoutePaths.series,
              displayOrder: 30,
            ),
          ],
        ),
        throwsArgumentError,
      );

      final OpenfinSectionDescriptor duplicateSection =
          OpenfinSectionDescriptor(
            id: 'shared.section',
            slotId: UiSlotIds.settingsDiagnostics,
            featureFlagId: FeatureFlagIds.sectionSettingsDiagnostics,
            priority: 10,
            titleKey: 'diag',
          );

      expect(
        () => ModuleRegistry(
          modules: <OpenfinModuleDescriptor>[
            buildSettingsModule(
              sections: <OpenfinSectionDescriptor>[
                duplicateSection,
                duplicateSection,
              ],
            ),
          ],
        ),
        throwsArgumentError,
      );
    });

    // Context: Multiple sections target the same UI slot with different priorities and mixed enabled flags.
    // Expected result: resolveActiveSectionsForSlot returns only enabled sections sorted by ascending priority and ID tie-breaker.
    test(
      'resolveActiveSectionsForSlot_mixedPriorities_returnsSortedEnabled',
      () {
        final ModuleRegistry registry = ModuleRegistry(
          modules: <OpenfinModuleDescriptor>[
            buildSettingsModule(
              sections: <OpenfinSectionDescriptor>[
                OpenfinSectionDescriptor(
                  id: 'section.b',
                  slotId: UiSlotIds.settingsAppearance,
                  featureFlagId: 'flag.b',
                  priority: 20,
                  titleKey: 'b',
                ),
                OpenfinSectionDescriptor(
                  id: 'section.a',
                  slotId: UiSlotIds.settingsAppearance,
                  featureFlagId: 'flag.a',
                  priority: 20,
                  titleKey: 'a',
                ),
                OpenfinSectionDescriptor(
                  id: 'section.disabled',
                  slotId: UiSlotIds.settingsAppearance,
                  featureFlagId: 'flag.disabled',
                  priority: 1,
                  titleKey: 'disabled',
                ),
                OpenfinSectionDescriptor(
                  id: 'section.first',
                  slotId: UiSlotIds.settingsAppearance,
                  featureFlagId: 'flag.first',
                  priority: 5,
                  titleKey: 'first',
                ),
              ],
            ),
          ],
        );

        final List<OpenfinSectionDescriptor> resolved = registry
            .resolveActiveSectionsForSlot(
              slotId: UiSlotIds.settingsAppearance,
              effectiveFlags: const <String, bool>{
                'flag.b': true,
                'flag.a': true,
                'flag.disabled': false,
                'flag.first': true,
              },
            );

        expect(
          resolved
              .map((OpenfinSectionDescriptor section) => section.id)
              .toList(),
          <String>['section.first', 'section.a', 'section.b'],
        );
        expect(
          registry.resolveActiveSectionsForSlot(
            slotId: UiSlotIds.settingsComponents,
            effectiveFlags: const <String, bool>{},
          ),
          isEmpty,
        );
      },
    );

    // Context: Route locations include nested sub-paths, query strings, trailing slashes, disabled modules, and unknown paths.
    // Expected result: isRouteLocationEnabled and resolveFallbackRoutePath enforce module flags and fall back to first enabled dock module or Settings.
    test(
      'isRouteLocationEnabled_nestedAndDisabledRoutes_resolvesFallbacks',
      () {
        final ModuleRegistry registry = ModuleRegistry(
          modules: <OpenfinModuleDescriptor>[
            buildMediaModule(
              id: ModuleIds.catalogue,
              flagId: FeatureFlagIds.moduleCatalogue,
              routePath: OpenfinRoutePaths.catalogue,
              displayOrder: 10,
            ),
            buildMediaModule(
              id: ModuleIds.movies,
              flagId: FeatureFlagIds.moduleMovies,
              routePath: OpenfinRoutePaths.movies,
              displayOrder: 20,
            ),
            buildSettingsModule(),
          ],
        );

        const Map<String, bool> moviesOnlyFlags = <String, bool>{
          FeatureFlagIds.moduleCatalogue: false,
          FeatureFlagIds.moduleMovies: true,
        };

        expect(
          registry.isRouteLocationEnabled(
            routeLocation: '/settings/integrations?source=movies',
            effectiveFlags: moviesOnlyFlags,
          ),
          isTrue,
        );
        expect(
          registry.isRouteLocationEnabled(
            routeLocation: '/catalogue/',
            effectiveFlags: moviesOnlyFlags,
          ),
          isFalse,
        );
        expect(
          registry.isRouteLocationEnabled(
            routeLocation: '/unknown',
            effectiveFlags: moviesOnlyFlags,
          ),
          isFalse,
        );
        expect(
          registry.resolveFallbackRoutePath(effectiveFlags: moviesOnlyFlags),
          OpenfinRoutePaths.movies,
        );
        expect(
          registry.resolveFallbackRoutePath(
            effectiveFlags: const <String, bool>{
              FeatureFlagIds.moduleCatalogue: false,
              FeatureFlagIds.moduleMovies: false,
            },
          ),
          OpenfinRoutePaths.settings,
        );
      },
    );
  });
}
