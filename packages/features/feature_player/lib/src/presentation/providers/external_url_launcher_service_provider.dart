import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable Riverpod provider supplying the active
/// [ExternalUrlLauncherService] used by the fullscreen trailer **Open
/// Externally** fallback action.
///
/// Overridden in `apps/openfin_mobile` with `UrlLauncherExternalUrlService`.
final Provider<ExternalUrlLauncherService> externalUrlLauncherServiceProvider =
    Provider<ExternalUrlLauncherService>(
      (Ref ref) => const NoopExternalUrlLauncherService(),
    );
