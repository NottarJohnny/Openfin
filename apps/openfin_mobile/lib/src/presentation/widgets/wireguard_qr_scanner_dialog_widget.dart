import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';

/// Elevated Glass QR scanner dialog wrapping [MobileScanner] to capture a
/// standard WireGuard `.conf` QR code strictly in memory.
///
/// Honors Openfin's `<= 2` `BackdropFilter` budget by using a single elevated
/// modal shell ([GlassModalDialogWidget]) while all inner notices, reticles,
/// and buttons remain zero-blur (`enableBlur: false`).
final class WireguardQrScannerDialogWidget extends StatefulWidget {
  /// Creates a [WireguardQrScannerDialogWidget].
  const WireguardQrScannerDialogWidget({
    this.onPermissionDenied,
    this.onScannerUnavailable,
    super.key,
  });

  /// Optional callback notified when the host OS denies camera permission.
  final VoidCallback? onPermissionDenied;

  /// Optional callback notified when camera hardware or the scanner controller
  /// is unavailable (for example on camera-less Android TV hardware).
  final VoidCallback? onScannerUnavailable;

  /// Presents [WireguardQrScannerDialogWidget] modally and returns the decoded
  /// QR payload string, or `null` when cancelled, permission-denied, or
  /// hardware-unavailable.
  static Future<String?> show({
    required BuildContext context,
    VoidCallback? onPermissionDenied,
    VoidCallback? onScannerUnavailable,
  }) {
    return showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) => WireguardQrScannerDialogWidget(
        onPermissionDenied: onPermissionDenied,
        onScannerUnavailable: onScannerUnavailable,
      ),
    );
  }

  @override
  State<WireguardQrScannerDialogWidget> createState() =>
      _WireguardQrScannerDialogWidgetState();
}

final class _WireguardQrScannerDialogWidgetState
    extends State<WireguardQrScannerDialogWidget> {
  static const double _scannerViewportHeight = 320.0;
  static const double _reticleDimension = 208.0;
  static const double _reticleBorderWidth = 2.0;

  late final MobileScannerController _scannerController;
  bool _hasCompletedScan = false;
  bool _hasNotifiedPermissionDenied = false;
  bool _hasNotifiedScannerUnavailable = false;

  @override
  void initState() {
    super.initState();
    _scannerController = MobileScannerController(
      formats: const <BarcodeFormat>[BarcodeFormat.qrCode],
      detectionSpeed: DetectionSpeed.noDuplicates,
    );
  }

  @override
  void dispose() {
    _scannerController.dispose();
    super.dispose();
  }

  void _handleBarcodeCapture(BarcodeCapture barcodeCapture) {
    if (_hasCompletedScan || !mounted) {
      return;
    }
    for (final Barcode barcode in barcodeCapture.barcodes) {
      final String? rawPayload = barcode.rawValue;
      if (rawPayload != null && rawPayload.trim().isNotEmpty) {
        _hasCompletedScan = true;
        Navigator.of(context).pop(rawPayload);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return GlassModalDialogWidget(
      title: localizations.wireguardQrScannerTitle,
      closeTooltip: localizations.wireguardQrScannerCancelAction,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          ClipRRect(
            borderRadius: OpenfinRadius.large,
            child: SizedBox(
              height: _scannerViewportHeight,
              child: Stack(
                alignment: Alignment.center,
                children: <Widget>[
                  Positioned.fill(
                    child: MobileScanner(
                      controller: _scannerController,
                      onDetect: _handleBarcodeCapture,
                      errorBuilder:
                          (
                            BuildContext errorContext,
                            MobileScannerException scannerError,
                          ) {
                            final bool isPermissionDenied =
                                scannerError.errorCode ==
                                MobileScannerErrorCode.permissionDenied;
                            if (isPermissionDenied) {
                              if (!_hasNotifiedPermissionDenied) {
                                _hasNotifiedPermissionDenied = true;
                                widget.onPermissionDenied?.call();
                              }
                            } else if (!_hasNotifiedScannerUnavailable) {
                              _hasNotifiedScannerUnavailable = true;
                              widget.onScannerUnavailable?.call();
                            }
                            return Center(
                              child: Padding(
                                padding: const EdgeInsets.all(
                                  OpenfinSpacing.medium,
                                ),
                                child: GlassNoticeBannerWidget(
                                  icon: isPermissionDenied
                                      ? Icons.no_photography_outlined
                                      : Icons.videocam_off_outlined,
                                  tone: isPermissionDenied
                                      ? GlassStatusTone.danger
                                      : GlassStatusTone.warning,
                                  title: isPermissionDenied
                                      ? localizations
                                            .wireguardQrScannerPermissionDeniedTitle
                                      : localizations
                                            .wireguardQrScannerUnavailableTitle,
                                  message: isPermissionDenied
                                      ? localizations
                                            .wireguardQrScannerPermissionDeniedMessage
                                      : localizations
                                            .wireguardQrScannerUnavailableMessage,
                                ),
                              ),
                            );
                          },
                    ),
                  ),
                  IgnorePointer(
                    child: Container(
                      width: _reticleDimension,
                      height: _reticleDimension,
                      decoration: BoxDecoration(
                        borderRadius: OpenfinRadius.large,
                        border: Border.all(
                          color: colorScheme.primary,
                          width: _reticleBorderWidth,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: OpenfinSpacing.medium),
          Text(
            localizations.wireguardQrScannerInstructions,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
      footer: Align(
        alignment: Alignment.centerRight,
        child: GlassActionButtonWidget(
          key: const ValueKey<String>('wireguard_qr_scanner_cancel_button'),
          label: localizations.wireguardQrScannerCancelAction,
          variant: GlassButtonVariant.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
    );
  }
}
