import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_catalogue/src/presentation/widgets/recovery/catalogue_connection_recovery_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('CatalogueConnectionRecoveryWidgetTest', () {
    Widget buildHarness({
      required Widget child,
      Locale locale = const Locale('en'),
    }) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: const OpenfinThemeConfiguration(),
        brightness: Brightness.dark,
      );

      return MaterialApp(
        theme: darkTheme,
        locale: locale,
        supportedLocales: FeatureCatalogueLocalizations.supportedLocales,
        localizationsDelegates:
            FeatureCatalogueLocalizations.localizationsDelegates,
        home: Scaffold(body: GlassAmbientBackdropWidget(child: child)),
      );
    }

    // Context: CatalogueConnectionRecoveryWidget renders VPN setup required, VPN disconnected, and missing active mode URL states in English and French.
    // Expected result: Displays the localized title and recovery CTA for each state and invokes onOpenIntegrations when tapped.
    testWidgets(
      'build_vpnSetupOrReconnectRequired_rendersLocalizedVpnRecoveryAndInvokesNetworkCta',
      (WidgetTester tester) async {
        int ctaInvocationCount = 0;

        await tester.pumpWidget(
          buildHarness(
            child: CatalogueConnectionRecoveryWidget(
              isVpnSetupRequired: true,
              onOpenIntegrations: () {
                ctaInvocationCount++;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('WireGuard VPN setup required'), findsOneWidget);
        await tester.tap(find.text('Open Network & VPN Settings'));
        await tester.pumpAndSettle();
        expect(ctaInvocationCount, 1);

        await tester.pumpWidget(
          buildHarness(
            locale: const Locale('fr'),
            child: CatalogueConnectionRecoveryWidget(
              isVpnDisconnected: true,
              onOpenIntegrations: () {
                ctaInvocationCount++;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('VPN WireGuard déconnecté'), findsOneWidget);
        await tester.tap(find.text('Ouvrir Réseau & VPN'));
        await tester.pumpAndSettle();
        expect(ctaInvocationCount, 2);

        await tester.pumpWidget(
          buildHarness(
            child: CatalogueConnectionRecoveryWidget(
              isMissingActiveModeUrl: true,
              onOpenIntegrations: () {
                ctaInvocationCount++;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Server URL required for active mode'),
          findsOneWidget,
        );
      },
    );
  });
}
