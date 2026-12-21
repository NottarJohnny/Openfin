import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur list of platform-supported WireGuard configuration methods:
/// 1. Import `.conf` file (hidden when [supportedImportMethods] omits
///    [WireguardImportMethod.configFile], such as on Android TV / Fire TV),
/// 2. Paste `.conf` text configuration,
/// 3. Scan QR code (hidden when [supportedImportMethods] omits
///    [WireguardImportMethod.qrCode], or disabled with fallback copy on
///    mobile/desktop hosts when `canScanQrCode` is `false`), and
/// 4. Structured manual form entry,
/// plus optional [additionalMethodTiles] for future phone-assisted TV
/// onboarding extensions (Lot 2 / Issue #62).
final class WireguardSetupMethodsGridWidget extends StatelessWidget {
  /// Creates a [WireguardSetupMethodsGridWidget].
  const WireguardSetupMethodsGridWidget({
    required this.canScanQrCode,
    required this.isActionInFlight,
    required this.onImportFilePressed,
    required this.onPasteConfigPressed,
    required this.onScanQrPressed,
    required this.onManualEntryPressed,
    this.supportedImportMethods = _allBuiltInImportMethods,
    this.isTvPlatform = false,
    this.additionalMethodTiles = const <Widget>[],
    super.key,
  });

  /// Default built-in set preserving all four onboarding methods on mobile.
  static const Set<WireguardImportMethod> _allBuiltInImportMethods =
      <WireguardImportMethod>{
        WireguardImportMethod.configFile,
        WireguardImportMethod.pasteConfig,
        WireguardImportMethod.qrCode,
        WireguardImportMethod.manualEntry,
      };

  /// Set of [WireguardImportMethod] options supported by the active platform.
  final Set<WireguardImportMethod> supportedImportMethods;

  /// Whether the host platform supports camera QR code scanning.
  final bool canScanQrCode;

  /// Whether the active host is `OpenfinAppPlatform.tv`, selecting TV-tailored
  /// manual onboarding copy.
  final bool isTvPlatform;

  /// Disables actions while an import or handshake verification is active.
  final bool isActionInFlight;

  /// Callback launching `.conf` file import.
  final VoidCallback onImportFilePressed;

  /// Callback opening the `.conf` text paste dialog.
  final VoidCallback onPasteConfigPressed;

  /// Callback launching the camera QR scanner overlay.
  final VoidCallback onScanQrPressed;

  /// Callback opening the structured manual form.
  final VoidCallback onManualEntryPressed;

  /// Optional extra setup method tiles (for example Lot 2 phone-assisted LAN
  /// QR Companion Portal onboarding) appended cleanly below built-in methods.
  final List<Widget> additionalMethodTiles;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final bool showConfigFile = supportedImportMethods.contains(
      WireguardImportMethod.configFile,
    );
    final bool showPasteConfig = supportedImportMethods.contains(
      WireguardImportMethod.pasteConfig,
    );
    final bool showQrCode = supportedImportMethods.contains(
      WireguardImportMethod.qrCode,
    );
    final bool showManualEntry = supportedImportMethods.contains(
      WireguardImportMethod.manualEntry,
    );
    final String sectionSubtitle =
        isTvPlatform || (!showConfigFile && !showQrCode)
        ? localizations.wireguardSetupSubtitleManualOnly
        : localizations.wireguardSetupSubtitle;

    final List<Widget> methodTiles = <Widget>[
      if (showConfigFile)
        GlassActionTileWidget(
          key: const ValueKey<String>('wireguard_setup_import_file_tile'),
          icon: Icons.upload_file_rounded,
          title: localizations.wireguardSetupImportFileTitle,
          subtitle: localizations.wireguardSetupImportFileSubtitle,
          onTap: isActionInFlight ? null : onImportFilePressed,
        ),
      if (showPasteConfig)
        GlassActionTileWidget(
          key: const ValueKey<String>('wireguard_setup_paste_config_tile'),
          icon: Icons.content_paste_rounded,
          title: localizations.wireguardSetupPasteTitle,
          subtitle: localizations.wireguardSetupPasteSubtitle,
          onTap: isActionInFlight ? null : onPasteConfigPressed,
        ),
      if (showQrCode)
        GlassActionTileWidget(
          key: const ValueKey<String>('wireguard_setup_scan_qr_tile'),
          icon: Icons.qr_code_scanner_rounded,
          title: localizations.wireguardSetupScanQrTitle,
          subtitle: canScanQrCode
              ? localizations.wireguardSetupScanQrSubtitle
              : localizations.wireguardSetupScanQrUnavailableSubtitle,
          onTap: !isActionInFlight && canScanQrCode ? onScanQrPressed : null,
        ),
      if (showManualEntry)
        GlassActionTileWidget(
          key: const ValueKey<String>('wireguard_setup_manual_entry_tile'),
          icon: Icons.tune_rounded,
          title: localizations.wireguardSetupManualTitle,
          subtitle: localizations.wireguardSetupManualSubtitle,
          onTap: isActionInFlight ? null : onManualEntryPressed,
        ),
      ...additionalMethodTiles,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.wireguardSetupTitle,
          subtitle: sectionSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        for (
          int tileIndex = 0;
          tileIndex < methodTiles.length;
          tileIndex++
        ) ...<Widget>[
          if (tileIndex > 0) const SizedBox(height: OpenfinSpacing.small),
          methodTiles[tileIndex],
        ],
      ],
    );
  }
}
