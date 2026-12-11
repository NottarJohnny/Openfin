import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/media_detail_preferences_view_state.dart';
import '../bootstrap/startup_preferences_snapshot_provider.dart';
import 'media_detail_preferences_service_provider.dart';

/// Riverpod provider exposing reactive [MediaDetailPreferencesViewState] and
/// live Media Detail pill visibility mutations via
/// [MediaDetailPreferencesNotifier].
final NotifierProvider<
  MediaDetailPreferencesNotifier,
  MediaDetailPreferencesViewState
>
mediaDetailPreferencesProvider =
    NotifierProvider<
      MediaDetailPreferencesNotifier,
      MediaDetailPreferencesViewState
    >(MediaDetailPreferencesNotifier.new);

/// Riverpod notifier orchestrating live visibility updates for the 10 Media
/// Detail metadata pill families and local persistence hydration.
final class MediaDetailPreferencesNotifier
    extends Notifier<MediaDetailPreferencesViewState> {
  @override
  MediaDetailPreferencesViewState build() {
    final StartupPreferencesSnapshot? startupSnapshot = ref.watch(
      startupPreferencesSnapshotProvider,
    );
    if (startupSnapshot != null) {
      // Seed Frame 1 synchronously from pre-first-frame bootstrap hydration so
      // Media Detail views never flash default pills before saved overrides load.
      return MediaDetailPreferencesViewState(
        preferences: startupSnapshot.mediaDetailPreferences,
        lastError: startupSnapshot.mediaDetailPreferencesRecoveryError,
      );
    }

    unawaited(Future<void>.microtask(loadMediaDetailPreferences));
    return const MediaDetailPreferencesViewState(
      preferences: MediaDetailDisplayPreferences.defaults,
    );
  }

  /// Hydrates the persisted [MediaDetailDisplayPreferences] from
  /// [MediaDetailPreferencesService].
  Future<void> loadMediaDetailPreferences() async {
    final MediaDetailPreferencesService service = ref.read(
      mediaDetailPreferencesServiceProvider,
    );
    final ObjectResult<MediaDetailDisplayPreferences> result = await service
        .getMediaDetailPreferences(const GetMediaDetailPreferencesRequest());
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Applies a partial update to the 10 Media Detail pill visibility toggles
  /// and persists the resulting preferences live.
  Future<void> updatePreferences(
    UpdateMediaDetailPreferencesRequest request,
  ) async {
    state = state.copyWith(isUpdating: true);
    final MediaDetailPreferencesService service = ref.read(
      mediaDetailPreferencesServiceProvider,
    );
    final ObjectResult<MediaDetailDisplayPreferences> result = await service
        .updateMediaDetailPreferences(request);
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Resets all 10 Media Detail pill visibility toggles back to `true`
  /// ([MediaDetailDisplayPreferences.defaults]).
  Future<void> resetToDefaults() async {
    state = state.copyWith(isUpdating: true);
    final MediaDetailPreferencesService service = ref.read(
      mediaDetailPreferencesServiceProvider,
    );
    final ObjectResult<MediaDetailDisplayPreferences> result = await service
        .resetMediaDetailPreferences(
          const ResetMediaDetailPreferencesRequest(),
        );
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Dismisses any active non-blocking preferences storage notice.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  void _applyResult(ObjectResult<MediaDetailDisplayPreferences> result) {
    final MediaDetailDisplayPreferences? resolvedPreferences = result.data;
    if (result.isSuccess && resolvedPreferences != null) {
      state = state.copyWith(
        preferences: resolvedPreferences,
        lastError: result.error,
        clearError: result.error == null,
        isUpdating: false,
      );
      return;
    }

    state = state.copyWith(
      lastError:
          result.error ??
          const OpenfinError(
            code: OpenfinErrorCodes.unexpected,
            localizationKey: OpenfinErrorLocalizationKeys.unexpected,
            technicalMessage:
                'MediaDetailPreferencesService returned a failed result '
                'without a structured OpenfinError payload.',
          ),
      isUpdating: false,
    );
  }
}
