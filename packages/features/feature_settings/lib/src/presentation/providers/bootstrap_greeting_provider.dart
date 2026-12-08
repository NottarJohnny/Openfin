import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import 'bootstrap_greeting_service_provider.dart';

/// Riverpod family provider resolving a localized [BootstrapGreeting] from
/// `openfin_core` for the requested [requestedLocaleTag].
final bootstrapGreetingProvider =
    FutureProvider.family<ObjectResult<BootstrapGreeting>, String>((
      Ref ref,
      String requestedLocaleTag,
    ) async {
      final BootstrapGreetingService greetingService = ref.watch(
        bootstrapGreetingServiceProvider,
      );
      return greetingService.getBootstrapGreeting(
        GetBootstrapGreetingRequest(localeCode: requestedLocaleTag),
      );
    });
