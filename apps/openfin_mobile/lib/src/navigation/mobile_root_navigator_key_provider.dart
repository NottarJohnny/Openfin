import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Riverpod provider supplying the root [GlobalKey] attached to
/// `openfin_mobile`'s top-level [GoRouter] [Navigator].
///
/// Enables platform services such as `MobileWireguardProfileImportService` to
/// present modal overlays (for example `WireguardQrScannerDialogWidget`)
/// without coupling `feature_settings` to mobile camera plugins.
final Provider<GlobalKey<NavigatorState>> mobileRootNavigatorKeyProvider =
    Provider<GlobalKey<NavigatorState>>((Ref ref) {
      return GlobalKey<NavigatorState>(
        debugLabel: 'openfin_mobile_root_navigator',
      );
    });
