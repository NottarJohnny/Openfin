import 'package:feature_settings/src/data/companion/companion_onboarding_html_renderer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openfin_core/openfin_core.dart';

void main() {
  group('CompanionOnboardingHtmlRendererTest', () {
    // Context: Renderer generates the full Phone Companion HTML page with all capabilities enabled and English initial locale.
    // Expected result: Produces a zero-CDN self-contained document with zero external HTTP/HTTPS URLs, centralized :root CSS variables, embedded EN+FR dictionary, and all three integration sections.
    test('render_containsZeroExternalUrlsAndIncludesEnFrDictionary', () {
      final String html = CompanionOnboardingHtmlRenderer.render(
        const CompanionOnboardingCapabilities(
          isWireguardEnabled: true,
          isJellyfinEnabled: true,
          isSeerrEnabled: true,
        ),
      );

      expect(html, contains('<!DOCTYPE html>'));
      expect(html, contains('<html lang="en">'));
      expect(html, contains(':root {'));
      expect(html, contains('--openfin-bg:'));
      expect(html, contains('--openfin-surface:'));
      expect(html, contains('--openfin-primary:'));

      // Zero external CDN links, script sources, or remote HTTP/HTTPS URLs.
      expect(html, isNot(contains('http://')));
      expect(html, isNot(contains('https://')));
      expect(html, isNot(contains('<link ')));
      expect(html, isNot(contains('<script src=')));
      expect(html, isNot(contains('fonts.googleapis')));
      expect(html, isNot(contains('cdn.')));

      // Embedded EN + FR localization dictionaries and in-page switcher.
      expect(html, contains('"pageTitle":"Openfin TV Setup"'));
      expect(html, contains('"pageTitle":"Configuration Openfin TV"'));
      expect(html, contains('id="lang-en"'));
      expect(html, contains('id="lang-fr"'));
      expect(html, contains('window.location.pathname'));

      // All three enabled sections rendered.
      expect(html, contains('id="section-wireguard"'));
      expect(html, contains('id="section-jellyfin"'));
      expect(html, contains('id="section-seerr"'));
    });

    // Context: Renderer is invoked with WireGuard disabled and French initial locale.
    // Expected result: Sets lang="fr", omits the WireGuard form section completely, and keeps Jellyfin and Seerr sections intact.
    test('render_disabledWireguardCapability_omitsWireguardSection', () {
      final String html = CompanionOnboardingHtmlRenderer.render(
        const CompanionOnboardingCapabilities(
          isWireguardEnabled: false,
          isJellyfinEnabled: true,
          isSeerrEnabled: true,
          initialLocaleCode: 'fr_FR',
        ),
      );

      expect(html, contains('<html lang="fr">'));
      expect(html, isNot(contains('id="section-wireguard"')));
      expect(html, isNot(contains('id="wg-file-input"')));
      expect(html, isNot(contains('id="wg-config"')));
      expect(html, contains('id="section-jellyfin"'));
      expect(html, contains('id="section-seerr"'));
    });
  });
}
