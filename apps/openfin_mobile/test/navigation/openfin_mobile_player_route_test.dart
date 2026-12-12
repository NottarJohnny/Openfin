import 'dart:async';

import 'package:feature_player/feature_player.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';
import 'package:openfin_mobile/src/app/openfin_mobile_app.dart';
import 'package:openfin_mobile/src/module/mobile_module_catalog.dart';
import 'package:openfin_mobile/src/module/mobile_module_registry_provider.dart';

void main() {
  group('OpenfinMobilePlayerRouteTest', () {
    Widget buildApp({required InMemoryKeyValueStore store}) {
      final ModuleRegistry moduleRegistry = MobileModuleCatalog.buildRegistry();
      return ProviderScope(
        overrides: [
          localKeyValueStoreProvider.overrideWithValue(store),
          mobileModuleRegistryProvider.overrideWithValue(moduleRegistry),
          featureFlagDefinitionsProvider.overrideWithValue(
            moduleRegistry.registeredFeatureFlags,
          ),
          playerVideoSurfaceBuilderProvider.overrideWithValue(
            (_, _, _, _) => const ColoredBox(color: Colors.black),
          ),
        ],
        child: const OpenfinMobileApp(locale: Locale('en')),
      );
    }

    // Context: User navigates from Library to /player with a MediaPlaybackIntent, then closes /player.
    // Expected result: /player mounts outside the ShellRoute (hiding FloatingGlassDockWidget) and returns cleanly to Library when closed.
    testWidgets(
      'navigateToPlayerRoute_hidesFloatingGlassDockAndReturnsCleanlyToLibrary',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        await tester.pumpWidget(buildApp(store: store));
        await tester.pumpAndSettle();

        // Navigate to Library first.
        final BuildContext initialDockContext = tester.element(
          find.byType(FloatingGlassDockWidget),
        );
        GoRouter.of(initialDockContext).go(OpenfinRoutePaths.library);
        await tester.pumpAndSettle();
        expect(find.byType(FloatingGlassDockWidget), findsOneWidget);

        // Push /player route with a MediaPlaybackIntent.
        final BuildContext dockContext = tester.element(
          find.byType(FloatingGlassDockWidget),
        );
        unawaited(
          GoRouter.of(dockContext).push(
            OpenfinRoutePaths.player,
            extra: const MediaPlaybackIntent(
              itemId: 'movie-1',
              title: 'Arrival',
              isSeries: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PlayerPage), findsOneWidget);
        expect(find.byType(FloatingGlassDockWidget), findsNothing);

        // Close player (unconfigured Jellyfin error overlay provides Close CTA).
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        expect(find.byType(PlayerPage), findsNothing);
        expect(find.byType(FloatingGlassDockWidget), findsOneWidget);
      },
    );

    // Context: capability.player.enabled is toggled OFF in Settings, and direct navigation to /player is attempted.
    // Expected result: GoRouter guard redirects cleanly away from /player without mounting PlayerPage.
    testWidgets(
      'navigateToPlayerRoute_capabilityPlayerDisabled_redirectsCleanly',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1200, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final InMemoryKeyValueStore store = InMemoryKeyValueStore();
        await tester.pumpWidget(buildApp(store: store));
        await tester.pumpAndSettle();

        // Toggle capability.player.enabled OFF via featureFlagsProvider.
        final ProviderContainer container = ProviderScope.containerOf(
          tester.element(find.byType(FloatingGlassDockWidget)),
        );
        await container
            .read(featureFlagsProvider.notifier)
            .setFlag(
              flagId: FeatureFlagIds.capabilityPlayerEnabled,
              isEnabled: false,
            );
        await tester.pumpAndSettle();

        final BuildContext dockContext = tester.element(
          find.byType(FloatingGlassDockWidget),
        );
        GoRouter.of(dockContext).go(
          OpenfinRoutePaths.player,
          extra: const MediaPlaybackIntent(
            itemId: 'movie-1',
            title: 'Arrival',
            isSeries: false,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(PlayerPage), findsNothing);
        expect(find.byType(FloatingGlassDockWidget), findsOneWidget);
      },
    );
  });
}
