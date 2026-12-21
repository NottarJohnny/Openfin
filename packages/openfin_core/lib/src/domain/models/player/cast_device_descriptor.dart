import 'package:meta/meta.dart';

import 'cast_protocol_type.dart';

/// Pure-Dart descriptor representing a discovered remote Cast receiver device.
@immutable
final class CastDeviceDescriptor {
  /// Creates a [CastDeviceDescriptor].
  const CastDeviceDescriptor({
    required this.id,
    required this.name,
    required this.protocol,
    this.modelName,
    this.ipAddress,
  });

  /// Stable platform-specific route or receiver identifier.
  final String id;

  /// Human-readable receiver display name (for example `"Living Room TV"`).
  final String name;

  /// Casting protocol supported by this receiver.
  final CastProtocolType protocol;

  /// Optional manufacturer/hardware model label (for example `"Chromecast"`).
  final String? modelName;

  /// Optional canonical LAN IPv4 address exposed by the native Cast SDK
  /// (for example `"192.168.1.88"` on Chromecast) used for Hybrid Receiver IPv4
  /// Pinning when relaying over WireGuard VPN (`ADR-0015`).
  ///
  /// Null when unavailable (for example on Apple AirPlay routes).
  final String? ipAddress;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is CastDeviceDescriptor &&
        other.id == id &&
        other.name == name &&
        other.protocol == protocol &&
        other.modelName == modelName &&
        other.ipAddress == ipAddress;
  }

  @override
  int get hashCode => Object.hash(id, name, protocol, modelName, ipAddress);

  @override
  String toString() {
    return 'CastDeviceDescriptor('
        'id: $id, '
        'name: $name, '
        'protocol: $protocol, '
        'modelName: $modelName, '
        'ipAddress: $ipAddress'
        ')';
  }
}
