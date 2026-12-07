import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import 'bootstrap_greeting_service_provider.dart';

/// Riverpod family provider resolving an [ObjectResult] wrapping
/// [BootstrapGreeting] for a requested device [localeCode].
final bootstrapGreetingProvider =
    FutureProvider.family<ObjectResult<BootstrapGreeting>, String>((
      Ref ref,
      String localeCode,
    ) async {
      final BootstrapGreetingService greetingService = ref.watch(
        bootstrapGreetingServiceProvider,
      );
      return greetingService.getBootstrapGreeting(
        GetBootstrapGreetingRequest(localeCode: localeCode),
      );
    });
