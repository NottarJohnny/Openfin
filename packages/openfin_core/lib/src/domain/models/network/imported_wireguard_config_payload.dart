import 'package:meta/meta.dart';

/// Transient in-memory payload returned after reading a `.conf` file or
/// decoding a WireGuard QR code.
///
/// ### Security Invariant
/// - [toString] masks [rawConfigText] as `<redacted>` because raw `.conf` and
///   QR payloads contain the client's secret `PrivateKey` and optional
///   `PresharedKey`.
@immutable
final class ImportedWireguardConfigPayload {
  /// Creates an immutable [ImportedWireguardConfigPayload].
  const ImportedWireguardConfigPayload({
    required this.rawConfigText,
    this.suggestedProfileName,
  });

  /// Placeholder emitted in [toString] instead of [rawConfigText].
  static const String redactedPayloadPlaceholder = '<redacted>';

  /// Raw `wg-quick` `.conf` configuration text held strictly in memory.
  final String rawConfigText;

  /// Optional profile name derived from the imported filename (without `.conf`).
  final String? suggestedProfileName;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is ImportedWireguardConfigPayload &&
        other.rawConfigText == rawConfigText &&
        other.suggestedProfileName == suggestedProfileName;
  }

  @override
  int get hashCode => Object.hash(rawConfigText, suggestedProfileName);

  @override
  String toString() {
    return 'ImportedWireguardConfigPayload('
        'rawConfigText: $redactedPayloadPlaceholder, '
        'suggestedProfileName: $suggestedProfileName'
        ')';
  }
}
