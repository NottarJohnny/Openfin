import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';

/// Zero-blur list of the 4 WireGuard configuration methods:
/// 1. Import `.conf` file,
/// 2. Paste `.conf` text configuration,
/// 3. Scan QR code (gracefully disabled with localized fallback copy on
///    camera-less devices such as Android TV, Desktop, or Web), and
/// 4. Structured manual form entry.
final class WireguardSetupMethodsGridWidget extends StatelessWidget {
  /// Creates a [WireguardSetupMethodsGridWidget].
  const WireguardSetupMethodsGridWidget({
    required this.canScanQrCode,
    required this.isActionInFlight,
    required this.onImportFilePressed,
    required this.onPasteConfigPressed,
    required this.onScanQrPressed,
    required this.onManualEntryPressed,
    super.key,
  });

  /// Whether the host platform supports camera QR code scanning.
  final bool canScanQrCode;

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

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: localizations.wireguardSetupTitle,
          subtitle: localizations.wireguardSetupSubtitle,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassActionTileWidget(
          key: const ValueKey<String>('wireguard_setup_import_file_tile'),
          icon: Icons.upload_file_rounded,
          title: localizations.wireguardSetupImportFileTitle,
          subtitle: localizations.wireguardSetupImportFileSubtitle,
          onTap: isActionInFlight ? null : onImportFilePressed,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassActionTileWidget(
          key: const ValueKey<String>('wireguard_setup_paste_config_tile'),
          icon: Icons.content_paste_rounded,
          title: localizations.wireguardSetupPasteTitle,
          subtitle: localizations.wireguardSetupPasteSubtitle,
          onTap: isActionInFlight ? null : onPasteConfigPressed,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassActionTileWidget(
          key: const ValueKey<String>('wireguard_setup_scan_qr_tile'),
          icon: Icons.qr_code_scanner_rounded,
          title: localizations.wireguardSetupScanQrTitle,
          subtitle: canScanQrCode
              ? localizations.wireguardSetupScanQrSubtitle
              : localizations.wireguardSetupScanQrUnavailableSubtitle,
          onTap: !isActionInFlight && canScanQrCode ? onScanQrPressed : null,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        GlassActionTileWidget(
          key: const ValueKey<String>('wireguard_setup_manual_entry_tile'),
          icon: Icons.tune_rounded,
          title: localizations.wireguardSetupManualTitle,
          subtitle: localizations.wireguardSetupManualSubtitle,
          onTap: isActionInFlight ? null : onManualEntryPressed,
        ),
      ],
    );
  }
}
