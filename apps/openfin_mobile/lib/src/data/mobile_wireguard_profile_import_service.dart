import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../presentation/widgets/wireguard_qr_scanner_dialog_widget.dart';

/// Mobile implementation of [WireguardProfileImportService] using `file_picker`
/// for in-memory `.conf` reading and `mobile_scanner` for camera QR scanning.
///
/// ### Security Invariants (`ADR-0013`)
/// - Picked `.conf` file bytes are decoded directly in memory and scrubbed from
///   the raw `Uint8List` buffer after UTF-8 decoding.
/// - Any transient copy staged by Android/iOS inside a temporary or
///   `file_picker` cache directory is deleted immediately after reading so no
///   plaintext `.conf` file remains in app storage, while original user files
///   outside cache directories are never touched.
final class MobileWireguardProfileImportService
    implements WireguardProfileImportService {
  /// Creates a [MobileWireguardProfileImportService].
  MobileWireguardProfileImportService({
    required BuildContext? Function() navigatorContextResolver,
    Future<String?> Function({
      required BuildContext context,
      VoidCallback? onPermissionDenied,
      VoidCallback? onScannerUnavailable,
    })?
    qrScannerDialogLauncher,
  }) : _navigatorContextResolver = navigatorContextResolver,
       _qrScannerDialogLauncher =
           qrScannerDialogLauncher ?? WireguardQrScannerDialogWidget.show;

  static const int _maximumConfigFileSizeBytes = 64 * 1024;

  final BuildContext? Function() _navigatorContextResolver;
  final Future<String?> Function({
    required BuildContext context,
    VoidCallback? onPermissionDenied,
    VoidCallback? onScannerUnavailable,
  })
  _qrScannerDialogLauncher;

  bool _isCameraHardwareUnavailable = false;

  @override
  bool get canPickConfigurationFile => true;

  @override
  bool get canScanQrCode {
    if (kIsWeb || _isCameraHardwareUnavailable) {
      return false;
    }
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  @override
  Set<WireguardImportMethod> get supportedImportMethods =>
      const <WireguardImportMethod>{
        WireguardImportMethod.configFile,
        WireguardImportMethod.pasteConfig,
        WireguardImportMethod.qrCode,
        WireguardImportMethod.manualEntry,
      };

  @override
  Future<ObjectResult<ImportedWireguardConfigPayload>> pickConfigurationFile(
    PickWireguardConfigFileRequest request,
  ) async {
    PlatformFile? pickedFile;
    try {
      pickedFile = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: const <String>['conf'],
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<ImportedWireguardConfigPayload>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardImportFailed,
          localizationKey: OpenfinErrorLocalizationKeys.wireguardImportFailed,
          technicalMessage: 'Platform file picker threw an exception.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    }

    if (pickedFile == null) {
      return ObjectResult<ImportedWireguardConfigPayload>.failure(
        actionType: request.actionType,
        status: ResultStatus.cancelled,
        error: const OpenfinError(
          code: OpenfinErrorCodes.wireguardImportCancelled,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardImportCancelled,
          technicalMessage: 'User cancelled WireGuard .conf file selection.',
        ),
      );
    }

    try {
      final int? reportedSize = pickedFile.lengthSync();
      if (reportedSize != null && reportedSize > _maximumConfigFileSizeBytes) {
        return ObjectResult<ImportedWireguardConfigPayload>.failure(
          actionType: request.actionType,
          status: ResultStatus.validationError,
          error: const OpenfinError(
            code: OpenfinErrorCodes.wireguardInvalidConfigFormat,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
            technicalMessage: 'Selected .conf file exceeds 64 KiB safety cap.',
          ),
        );
      }

      final Uint8List rawBytes = await pickedFile.readAsBytes();
      if (rawBytes.isEmpty || rawBytes.length > _maximumConfigFileSizeBytes) {
        rawBytes.fillRange(0, rawBytes.length, 0);
        return ObjectResult<ImportedWireguardConfigPayload>.failure(
          actionType: request.actionType,
          status: ResultStatus.validationError,
          error: const OpenfinError(
            code: OpenfinErrorCodes.wireguardInvalidConfigFormat,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardInvalidConfigFormat,
            technicalMessage:
                'Selected .conf file is empty or exceeds 64 KiB safety cap.',
          ),
        );
      }

      final String decodedConfigText;
      try {
        decodedConfigText = utf8.decode(rawBytes);
      } finally {
        rawBytes.fillRange(0, rawBytes.length, 0);
      }

      return ObjectResult<ImportedWireguardConfigPayload>.success(
        actionType: request.actionType,
        data: ImportedWireguardConfigPayload(
          rawConfigText: decodedConfigText,
          suggestedProfileName: _deriveProfileName(pickedFile.name),
        ),
      );
    } on Object catch (caughtError, stackTrace) {
      return ObjectResult<ImportedWireguardConfigPayload>.failure(
        actionType: request.actionType,
        error: OpenfinError(
          code: OpenfinErrorCodes.wireguardImportFailed,
          localizationKey: OpenfinErrorLocalizationKeys.wireguardImportFailed,
          technicalMessage: 'Failed to decode selected WireGuard .conf file.',
          cause: caughtError.runtimeType,
          stackTrace: stackTrace,
        ),
      );
    } finally {
      await _deleteTransientPickerCacheCopyIfPresent(pickedFile.path);
    }
  }

  @override
  Future<ObjectResult<ImportedWireguardConfigPayload>> scanQrCode(
    ScanWireguardQrCodeRequest request,
  ) async {
    if (!canScanQrCode) {
      return ObjectResult<ImportedWireguardConfigPayload>.failure(
        actionType: request.actionType,
        status: ResultStatus.validationError,
        error: const OpenfinError(
          code: OpenfinErrorCodes.wireguardQrScannerUnavailable,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardQrScannerUnavailable,
          technicalMessage: 'QR scanning is unsupported on this platform.',
        ),
      );
    }

    final BuildContext? navigatorContext = _navigatorContextResolver();
    if (navigatorContext == null || !navigatorContext.mounted) {
      return ObjectResult<ImportedWireguardConfigPayload>.failure(
        actionType: request.actionType,
        error: const OpenfinError(
          code: OpenfinErrorCodes.wireguardQrScannerUnavailable,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardQrScannerUnavailable,
          technicalMessage: 'No active navigator context for QR scanner modal.',
        ),
      );
    }

    bool permissionWasDenied = false;
    bool scannerWasUnavailable = false;
    final String? scannedText = await _qrScannerDialogLauncher(
      context: navigatorContext,
      onPermissionDenied: () {
        permissionWasDenied = true;
      },
      onScannerUnavailable: () {
        scannerWasUnavailable = true;
        _isCameraHardwareUnavailable = true;
      },
    );

    if (scannedText == null || scannedText.trim().isEmpty) {
      if (permissionWasDenied) {
        return ObjectResult<ImportedWireguardConfigPayload>.failure(
          actionType: request.actionType,
          status: ResultStatus.unauthorized,
          error: const OpenfinError(
            code: OpenfinErrorCodes.wireguardCameraPermissionDenied,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardCameraPermissionDenied,
            technicalMessage: 'Camera permission was denied during QR scan.',
          ),
        );
      }
      if (scannerWasUnavailable) {
        return ObjectResult<ImportedWireguardConfigPayload>.failure(
          actionType: request.actionType,
          status: ResultStatus.validationError,
          error: const OpenfinError(
            code: OpenfinErrorCodes.wireguardQrScannerUnavailable,
            localizationKey:
                OpenfinErrorLocalizationKeys.wireguardQrScannerUnavailable,
            technicalMessage:
                'Camera hardware or scanner controller is unavailable on this '
                'device.',
          ),
        );
      }
      return ObjectResult<ImportedWireguardConfigPayload>.failure(
        actionType: request.actionType,
        status: ResultStatus.cancelled,
        error: const OpenfinError(
          code: OpenfinErrorCodes.wireguardImportCancelled,
          localizationKey:
              OpenfinErrorLocalizationKeys.wireguardImportCancelled,
          technicalMessage: 'User dismissed the WireGuard QR scanner dialog.',
        ),
      );
    }

    return ObjectResult<ImportedWireguardConfigPayload>.success(
      actionType: request.actionType,
      data: ImportedWireguardConfigPayload(rawConfigText: scannedText),
    );
  }

  static String? _deriveProfileName(String rawFileName) {
    String trimmed = rawFileName.trim();
    if (trimmed.toLowerCase().endsWith('.conf')) {
      trimmed = trimmed.substring(0, trimmed.length - 5).trim();
    }
    return trimmed.isEmpty ? null : trimmed;
  }

  static Future<void> _deleteTransientPickerCacheCopyIfPresent(
    String? candidatePath,
  ) async {
    if (kIsWeb || candidatePath == null || candidatePath.trim().isEmpty) {
      return;
    }
    final String normalizedLower = candidatePath
        .replaceAll(r'\', '/')
        .toLowerCase();
    // WHY: Only remove files staged inside an app/OS temporary or `file_picker`
    // cache directory so a desktop user's original `.conf` file is never
    // deleted.
    final bool isTransientPickerCopy =
        normalizedLower.contains('/file_picker/') ||
        normalizedLower.contains('/cache/') ||
        normalizedLower.contains('/tmp/') ||
        normalizedLower.contains('/caches/');
    if (!isTransientPickerCopy) {
      return;
    }
    try {
      final File cachedFile = File(candidatePath);
      if (await cachedFile.exists()) {
        await cachedFile.delete();
      }
    } on FileSystemException {
      // Best-effort cleanup of OS picker temp cache; secret bytes in memory
      // were already scrubbed and no vault fallback occurred.
    }
  }
}
