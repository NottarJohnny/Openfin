import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Riverpod provider supplying an optional pre-hydrated
/// [StartupPreferencesSnapshot] resolved prior to mounting Frame 1.
///
/// Composition roots (such as `OpenfinMobileBootstrap`) override this provider
/// with the pre-first-frame hydration snapshot so theme mode, 3-role accents,
/// Reduced Transparency, interface locale, and active feature flags render
/// synchronously on Frame 1 with zero startup flash. Defaults to `null` so
/// standalone widget tests automatically fall back to microtask hydration.
final Provider<StartupPreferencesSnapshot?> startupPreferencesSnapshotProvider =
    Provider<StartupPreferencesSnapshot?>((Ref ref) {
      return null;
    });
