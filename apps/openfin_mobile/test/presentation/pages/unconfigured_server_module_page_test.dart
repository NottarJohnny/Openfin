import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';
import 'package:openfin_mobile/src/l10n/generated/openfin_mobile_localizations.dart';
import 'package:openfin_mobile/src/presentation/pages/unconfigured_server_module_page.dart';

void main() {
  group('UnconfiguredServerModulePageTest', () {
    Widget buildUnconfiguredHarness({
      required String moduleId,
      required IntegrationType requiredIntegration,
      required Size viewportSize,
      required double dockBottomInset,
      List<String>? navigatedRoutes,
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      final GoRouter router = GoRouter(
        initialLocation: '/$moduleId',
        routes: <RouteBase>[
          GoRoute(
            path: '/$moduleId',
            builder: (BuildContext context, GoRouterState state) {
              return Scaffold(
                body: GlassAmbientBackdropWidget(
                  child: GlassDockInsetScope(
                    bottomInset: dockBottomInset,
                    child: UnconfiguredServerModulePage(
                      moduleId: moduleId,
                      requiredIntegration: requiredIntegration,
                    ),
                  ),
                ),
              );
            },
          ),
          GoRoute(
            path: OpenfinRoutePaths.settingsIntegrations,
            builder: (BuildContext context, GoRouterState state) {
              navigatedRoutes?.add(OpenfinRoutePaths.settingsIntegrations);
              return const Scaffold(
                body: Text('Integrations Settings Destination'),
              );
            },
          ),
        ],
      );

      return MediaQuery(
        data: MediaQueryData(size: viewportSize),
        child: MaterialApp.router(
          theme: darkTheme,
          locale: const Locale('en'),
          supportedLocales: OpenfinMobileLocalizations.supportedLocales,
          localizationsDelegates:
              OpenfinMobileLocalizations.localizationsDelegates,
          routerConfig: router,
        ),
      );
    }

    // Context: UnconfiguredServerModulePage (for Movies / Jellyfin) renders inside GlassDockInsetScope(bottomInset: 100) on a compact portrait viewport (390x844).
    // Expected result: Outer GlassSurfaceWidget extends full-bleed to 844.0 beneath the dock while the "Configure in Settings" CTA sits cleanly above 844.0 - 100.0 and tapping it navigates to /settings/integrations.
    testWidgets(
      'build_compactWithDockInsetScope_extendsOuterGlassPaneBeneathDockAndKeepsCtaAboveDock',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final List<String> navigatedRoutes = <String>[];

        await tester.pumpWidget(
          buildUnconfiguredHarness(
            moduleId: ModuleIds.movies,
            requiredIntegration: IntegrationType.jellyfin,
            viewportSize: const Size(390, 844),
            dockBottomInset: 100,
            navigatedRoutes: navigatedRoutes,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('unconfigured_module_movies')),
          findsOneWidget,
        );
        expect(find.text('Jellyfin Server Not Configured'), findsOneWidget);

        final Rect outerPaneRect = tester.getRect(
          find
              .descendant(
                of: find.byType(GlassSinglePaneScaffold),
                matching: find.byType(GlassSurfaceWidget),
              )
              .first,
        );
        expect(outerPaneRect.bottom, 844.0);

        final Finder ctaFinder = find.text('Configure in Settings');
        final Rect ctaRect = tester.getRect(ctaFinder);
        expect(ctaRect.bottom, lessThanOrEqualTo(844.0 - 100.0));

        await tester.tap(ctaFinder);
        await tester.pumpAndSettle();

        expect(navigatedRoutes, <String>[
          OpenfinRoutePaths.settingsIntegrations,
        ]);
        expect(find.text('Integrations Settings Destination'), findsOneWidget);
      },
    );

    // Context: UnconfiguredServerModulePage (for Series / Jellyfin) renders inside GlassDockInsetScope(bottomInset: 100) on a landscape viewport (1280x800).
    // Expected result: Outer GlassSurfaceWidget extends down to 800.0 - OpenfinSpacing.small beneath the dock while the CTA sits above 800.0 - 100.0.
    testWidgets(
      'build_landscapeWithDockInsetScope_extendsOuterGlassPaneBeneathDock',
      (WidgetTester tester) async {
        tester.view.physicalSize = const Size(1280, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildUnconfiguredHarness(
            moduleId: ModuleIds.series,
            requiredIntegration: IntegrationType.jellyfin,
            viewportSize: const Size(1280, 800),
            dockBottomInset: 100,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey<String>('unconfigured_module_series')),
          findsOneWidget,
        );
        expect(find.text('Jellyfin Server Not Configured'), findsOneWidget);

        final Rect outerPaneRect = tester.getRect(
          find
              .descendant(
                of: find.byType(GlassSinglePaneScaffold),
                matching: find.byType(GlassSurfaceWidget),
              )
              .first,
        );
        expect(outerPaneRect.bottom, 800.0 - OpenfinSpacing.small);

        final Finder ctaFinder = find.text('Configure in Settings');
        final Rect ctaRect = tester.getRect(ctaFinder);
        expect(ctaRect.bottom, lessThanOrEqualTo(800.0 - 100.0));
      },
    );
  });
}
