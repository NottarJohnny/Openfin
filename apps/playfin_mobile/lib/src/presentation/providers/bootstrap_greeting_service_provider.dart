import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playfin_core/playfin_core.dart';

/// Riverpod composition binding supplying the active [BootstrapGreetingService]
/// implementation to the mobile application.
///
/// Overridable in tests via `ProviderScope(overrides: [...])`.
final Provider<BootstrapGreetingService> bootstrapGreetingServiceProvider =
    Provider<BootstrapGreetingService>((ref) {
      return const LocalBootstrapGreetingService();
    });
