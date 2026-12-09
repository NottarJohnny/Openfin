import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying the active offline [BootstrapGreetingService]
/// used by the Runtime Diagnostics section inside Settings.
final Provider<BootstrapGreetingService> bootstrapGreetingServiceProvider =
    Provider<BootstrapGreetingService>((Ref ref) {
      return const LocalBootstrapGreetingService();
    });
