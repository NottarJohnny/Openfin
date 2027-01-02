import 'package:openfin_core/openfin_core.dart';

import 'io_companion_onboarding_server_service.dart';

/// Instantiates the native `dart:io` [CompanionOnboardingServerService] bound
/// strictly to private RFC 1918 LAN IPv4 interfaces.
CompanionOnboardingServerService
createDefaultCompanionOnboardingServerService() {
  return IoCompanionOnboardingServerService();
}
