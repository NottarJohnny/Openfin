import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../../data/companion/companion_onboarding_server_service_factory.dart';

/// Riverpod provider exposing [CompanionOnboardingServerService].
///
/// Defaults to the platform-appropriate factory (`IoCompanionOnboardingServerService`
/// on native IO targets, `UnsupportedCompanionOnboardingServerService` on Web)
/// with automatic `ref.onDispose` socket teardown, and can be overridden at app
/// composition roots or in tests.
final Provider<CompanionOnboardingServerService>
companionOnboardingServerServiceProvider =
    Provider<CompanionOnboardingServerService>((Ref ref) {
      final CompanionOnboardingServerService service =
          createDefaultCompanionOnboardingServerService();
      ref.onDispose(() {
        unawaited(
          service.stopSession(
            const StopCompanionOnboardingRequest(reason: 'provider_disposed'),
          ),
        );
      });
      return service;
    });
