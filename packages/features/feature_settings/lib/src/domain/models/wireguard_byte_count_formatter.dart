/// Pure-Dart formatter converting raw WireGuard RX/TX byte counters into
/// human-readable IEC binary units (`B`, `KiB`, `MiB`, `GiB`).
abstract final class WireguardByteCountFormatter {
  static const int _bytesPerKibibyte = 1024;
  static const int _bytesPerMebibyte = 1024 * 1024;
  static const int _bytesPerGibibyte = 1024 * 1024 * 1024;

  /// Formats [byteCount] into a compact telemetry readout (for example `512 B`,
  /// `18.4 KiB`, `4.2 MiB`, or `1.35 GiB`).
  static String formatBytes(int byteCount) {
    final int safeBytes = byteCount < 0 ? 0 : byteCount;
    if (safeBytes < _bytesPerKibibyte) {
      return '$safeBytes B';
    }
    if (safeBytes < _bytesPerMebibyte) {
      final double kibibytes = safeBytes / _bytesPerKibibyte;
      return '${kibibytes.toStringAsFixed(1)} KiB';
    }
    if (safeBytes < _bytesPerGibibyte) {
      final double mebibytes = safeBytes / _bytesPerMebibyte;
      return '${mebibytes.toStringAsFixed(1)} MiB';
    }
    final double gibibytes = safeBytes / _bytesPerGibibyte;
    return '${gibibytes.toStringAsFixed(2)} GiB';
  }
}
