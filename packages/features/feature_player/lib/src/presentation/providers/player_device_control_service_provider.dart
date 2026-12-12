import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active
/// [PlayerDeviceControlService] (wakelock, brightness, volume, and PiP).
///
/// Defaults to [NoopPlayerDeviceControlService] and is overridden in
/// `apps/openfin_mobile` with `MobilePlayerDeviceControlService`.
final Provider<PlayerDeviceControlService> playerDeviceControlServiceProvider =
    Provider<PlayerDeviceControlService>(
      (Ref ref) => const NoopPlayerDeviceControlService(),
    );
