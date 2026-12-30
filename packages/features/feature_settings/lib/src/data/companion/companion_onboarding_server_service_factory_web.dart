import 'package:openfin_core/openfin_core.dart';

/// Instantiates the inert fallback [CompanionOnboardingServerService] on Web
/// targets where binding local LAN HTTP sockets is unsupported.
CompanionOnboardingServerService
createDefaultCompanionOnboardingServerService() {
  return const UnsupportedCompanionOnboardingServerService();
}
