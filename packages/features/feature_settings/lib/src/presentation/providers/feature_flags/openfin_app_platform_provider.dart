import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider exposing the active host [OpenfinAppPlatform] used to
/// scope feature flags, Settings sections, and platform-specific capabilities.
///
/// Defaults to [OpenfinAppPlatform.mobile] and is overridden explicitly by each
/// app composition root (`OpenfinAppPlatform.mobile` in `apps/openfin_mobile`,
/// `OpenfinAppPlatform.tv` in `apps/openfin_tv`).
final Provider<OpenfinAppPlatform> openfinAppPlatformProvider =
    Provider<OpenfinAppPlatform>((Ref ref) => OpenfinAppPlatform.mobile);
