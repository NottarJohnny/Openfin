import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying [WireguardProfileImportService] for `.conf` file
/// picking and mobile camera QR code scanning.
///
/// Defaults to [UnsupportedWireguardProfileImportService] so `feature_settings`
/// remains pure-Flutter without direct platform plugin dependencies.
final Provider<WireguardProfileImportService>
wireguardProfileImportServiceProvider = Provider<WireguardProfileImportService>(
  (Ref ref) {
    return const UnsupportedWireguardProfileImportService();
  },
);
