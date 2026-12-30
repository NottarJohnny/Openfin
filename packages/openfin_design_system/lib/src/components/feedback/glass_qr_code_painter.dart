import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';

/// Pixel-aligned [CustomPainter] rendering a pure-Dart [QrImage] matrix onto an
/// opaque high-contrast quiet zone.
///
/// Uses integer-snapped module bounds (`floorToDouble` / `ceilToDouble`) so
/// adjacent dark modules never show faint sub-pixel anti-aliasing seams on
/// fractional-DPI television and smartphone panels.
final class GlassQrCodePainter extends CustomPainter {
  /// Creates a [GlassQrCodePainter] for [qrImage].
  const GlassQrCodePainter({
    required this.qrImage,
    this.encodedData,
    this.quietZoneModules = defaultQuietZoneModules,
    this.backgroundColor = opaqueWhiteQuietZoneColor,
    this.moduleColor = opaqueBlackModuleColor,
  });

  /// ISO/IEC 18004 standard 4-module quiet zone around QR finder patterns.
  static const int defaultQuietZoneModules = 4;

  /// Guaranteed opaque white quiet-zone color for reliable camera decoding.
  static const Color opaqueWhiteQuietZoneColor = Color(0xFFFFFFFF);

  /// Guaranteed opaque black module color for maximum contrast ratio (`21:1`).
  static const Color opaqueBlackModuleColor = Color(0xFF000000);

  /// Precomputed pure-Dart QR matrix generated from `package:qr`.
  final QrImage qrImage;

  /// Optional source payload string used to short-circuit [shouldRepaint].
  final String? encodedData;

  /// Number of blank quiet-zone modules surrounding each edge of the matrix.
  final int quietZoneModules;

  /// Solid background fill color (defaults to `#FFFFFF`).
  final Color backgroundColor;

  /// Solid dark module fill color (defaults to `#000000`).
  final Color moduleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint backgroundPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.fill;
    canvas.drawRect(Offset.zero & size, backgroundPaint);

    final int moduleCount = qrImage.moduleCount;
    if (moduleCount <= 0) {
      return;
    }

    final int effectiveQuietZone = math.max(0, quietZoneModules);
    final int totalModules = moduleCount + (effectiveQuietZone * 2);
    final double squareExtent = math.min(size.width, size.height);
    if (squareExtent <= 0) {
      return;
    }

    final double moduleSize = squareExtent / totalModules;
    final double originX = (size.width - squareExtent) / 2.0;
    final double originY = (size.height - squareExtent) / 2.0;

    final Paint modulePaint = Paint()
      ..color = moduleColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = false;

    for (int rowIndex = 0; rowIndex < moduleCount; rowIndex++) {
      final double rawTop =
          originY + ((rowIndex + effectiveQuietZone) * moduleSize);
      final double rawBottom =
          originY + ((rowIndex + effectiveQuietZone + 1) * moduleSize);
      final double snappedTop = rawTop.floorToDouble();
      final double snappedBottom = rawBottom.ceilToDouble();

      for (int columnIndex = 0; columnIndex < moduleCount; columnIndex++) {
        if (!qrImage.isDark(rowIndex, columnIndex)) {
          continue;
        }
        final double rawLeft =
            originX + ((columnIndex + effectiveQuietZone) * moduleSize);
        final double rawRight =
            originX + ((columnIndex + effectiveQuietZone + 1) * moduleSize);
        canvas.drawRect(
          Rect.fromLTRB(
            rawLeft.floorToDouble(),
            snappedTop,
            rawRight.ceilToDouble(),
            snappedBottom,
          ),
          modulePaint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant GlassQrCodePainter oldDelegate) {
    if (encodedData != null && oldDelegate.encodedData != null) {
      return encodedData != oldDelegate.encodedData ||
          quietZoneModules != oldDelegate.quietZoneModules ||
          backgroundColor != oldDelegate.backgroundColor ||
          moduleColor != oldDelegate.moduleColor;
    }
    return qrImage != oldDelegate.qrImage ||
        quietZoneModules != oldDelegate.quietZoneModules ||
        backgroundColor != oldDelegate.backgroundColor ||
        moduleColor != oldDelegate.moduleColor;
  }
}
