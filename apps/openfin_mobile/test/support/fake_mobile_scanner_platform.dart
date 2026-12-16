import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Deterministic [MobileScannerPlatform] test double for exercising
/// `WireguardQrScannerDialogWidget` without host camera hardware.
final class FakeMobileScannerPlatform extends MobileScannerPlatform {
  /// Creates a [FakeMobileScannerPlatform] optionally throwing [startException]
  /// when [start] is invoked.
  FakeMobileScannerPlatform({this.startException});

  final StreamController<BarcodeCapture?> _barcodesController =
      StreamController<BarcodeCapture?>.broadcast();

  /// Optional [MobileScannerException] thrown by [start] to simulate permission
  /// denial or missing camera hardware.
  MobileScannerException? startException;

  @override
  Stream<BarcodeCapture?> get barcodesStream => _barcodesController.stream;

  @override
  Stream<TorchState> get torchStateStream => const Stream<TorchState>.empty();

  @override
  Stream<double> get zoomScaleStateStream => const Stream<double>.empty();

  @override
  Widget buildCameraView() => const SizedBox.expand();

  @override
  Future<MobileScannerViewAttributes> start(StartOptions startOptions) async {
    final MobileScannerException? configuredException = startException;
    if (configuredException != null) {
      throw configuredException;
    }
    return const MobileScannerViewAttributes(
      cameraDirection: CameraFacing.back,
      currentTorchMode: TorchState.off,
      size: Size(640, 480),
      numberOfCameras: 1,
    );
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> updateScanWindow(Rect? window) async {}

  @override
  Future<void> resetZoomScale() async {}

  @override
  Future<void> setZoomScale(double zoomScale) async {}

  @override
  Future<void> dispose() async {}

  /// Emits [rawQrText] as a scanned QR [BarcodeCapture] to active listeners.
  void emitQrCode(String rawQrText) {
    if (!_barcodesController.isClosed) {
      _barcodesController.add(
        BarcodeCapture(
          barcodes: <Barcode>[
            Barcode(format: BarcodeFormat.qrCode, rawValue: rawQrText),
          ],
          size: const Size(640, 480),
        ),
      );
    }
  }

  /// Closes internal broadcast streams when a test completes.
  Future<void> closeStreams() async {
    await _barcodesController.close();
  }
}
