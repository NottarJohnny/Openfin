import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Overridable reactive boolean provider reflecting the live state of
/// `FeatureFlagIds.capabilityDetailTrailers`.
///
/// When toggled from `true` to `false` while `TrailerPlayerPage` is open, the
/// page automatically closes and returns cleanly to the underlying detail view.
final Provider<bool> trailerCapabilityEnabledProvider = Provider<bool>(
  (Ref ref) => true,
);
