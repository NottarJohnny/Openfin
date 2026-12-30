import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'glass_qr_code_painter.dart';

/// Zero-blur Liquid Glass card presenting a scannable QR code on a guaranteed
/// opaque `#FFFFFF` quiet zone with `#000000` modules.
///
/// ### Performance & Accessibility Invariants
/// - **Zero extra `BackdropFilter` layers**: Renders on
///   `GlassSurfaceLevel.subtle` with `enableBlur: false` so mounting inside an
///   elevated `GlassModalDialogWidget` never exceeds Openfin's 2-layer GPU blur
///   budget.
/// - **Guaranteed Scanner Contrast (`21:1`)**: Preserves solid `#FFFFFF` quiet
///   zone (4-module margin) and `#000000` modules across Dark Cinema, Light
///   mode, and Reduced Transparency mode so phone cameras decode reliably from
///   living-room distances.
final class GlassQrCodeCardWidget extends StatelessWidget {
  /// Creates a [GlassQrCodeCardWidget] encoding [data].
  const GlassQrCodeCardWidget({
    required this.data,
    this.size = defaultQrDimension,
    this.caption,
    this.semanticsLabel,
    this.errorCorrectLevel = QrErrorCorrectLevel.M,
    this.quietZoneModules = GlassQrCodePainter.defaultQuietZoneModules,
    super.key,
  });

  /// Default rendered square size (`220dp`) balancing 10-foot TV scannability
  /// with compact mobile dialog layouts.
  static const double defaultQrDimension = 220.0;

  /// Raw string encoded into the QR symbol (for example a LAN pairing URL).
  final String data;

  /// Square width and height in logical pixels allocated to the QR canvas.
  final double size;

  /// Optional localized caption rendered beneath the white QR frame.
  final String? caption;

  /// Optional accessibility label announced by screen readers.
  final String? semanticsLabel;

  /// QR error correction level (defaults to `QrErrorCorrectLevel.M`).
  final int errorCorrectLevel;

  /// Number of blank quiet-zone modules on each side (defaults to `4`).
  final int quietZoneModules;

  @override
  Widget build(BuildContext context) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final String trimmedData = data.trim();
    final QrImage? qrImage = trimmedData.isEmpty
        ? null
        : QrImage(
            QrCode.fromData(
              data: trimmedData,
              errorCorrectLevel: errorCorrectLevel,
            ),
          );

    return Semantics(
      image: true,
      label: semanticsLabel ?? caption,
      child: GlassSurfaceWidget(
        enableBlur: false,
        padding: const EdgeInsets.all(OpenfinSpacing.medium),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // WHY: Camera QR scanners fail on translucent or inverted themes.
            // This solid white plate with a 4-module quiet zone is intentionally
            // exempt from theme tinting and Reduced Transparency shifts.
            DecoratedBox(
              decoration: const BoxDecoration(
                color: GlassQrCodePainter.opaqueWhiteQuietZoneColor,
                borderRadius: OpenfinRadius.medium,
              ),
              child: ClipRRect(
                borderRadius: OpenfinRadius.medium,
                child: SizedBox(
                  width: size,
                  height: size,
                  child: qrImage != null
                      ? CustomPaint(
                          painter: GlassQrCodePainter(
                            qrImage: qrImage,
                            encodedData: trimmedData,
                            quietZoneModules: quietZoneModules,
                          ),
                        )
                      : const Center(
                          child: Icon(
                            Icons.qr_code_2_rounded,
                            size: OpenfinSpacing.minimumTouchTarget,
                            color: GlassQrCodePainter.opaqueBlackModuleColor,
                          ),
                        ),
                ),
              ),
            ),
            if (caption != null && caption!.trim().isNotEmpty) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.small),
              Text(
                caption!,
                textAlign: TextAlign.center,
                style: textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
