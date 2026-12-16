import 'package:feature_library/feature_library.dart';
import 'package:feature_library/src/presentation/widgets/recovery/library_connection_recovery_widget.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('LibraryConnectionRecoveryWidgetTest', () {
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
        supportedLocales: FeatureLibraryLocalizations.supportedLocales,
        localizationsDelegates:
            FeatureLibraryLocalizations.localizationsDelegates,
        home: Scaffold(body: GlassAmbientBackdropWidget(child: child)),
      );
    }

    // Context: LibraryConnectionRecoveryWidget renders VPN setup required, VPN disconnected, and missing active mode URL states in English and French.
    // Expected result: Displays the localized title and recovery CTA for each state and invokes onOpenIntegrations when tapped.
    testWidgets(
      'build_vpnSetupOrReconnectRequired_rendersLocalizedVpnRecoveryAndInvokesNetworkCta',
      (WidgetTester tester) async {
        int ctaInvocationCount = 0;

        await tester.pumpWidget(
          buildHarness(
            child: LibraryConnectionRecoveryWidget(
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
            child: LibraryConnectionRecoveryWidget(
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
            child: LibraryConnectionRecoveryWidget(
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
