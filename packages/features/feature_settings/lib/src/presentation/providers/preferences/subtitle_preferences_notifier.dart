import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/subtitle_preferences_view_state.dart';
import '../bootstrap/startup_preferences_snapshot_provider.dart';
import 'subtitle_preferences_service_provider.dart';

/// Riverpod provider exposing reactive [SubtitlePreferencesViewState] and live
/// subtitle appearance mutations via [SubtitlePreferencesNotifier].
final NotifierProvider<
  SubtitlePreferencesNotifier,
  SubtitlePreferencesViewState
>
subtitlePreferencesProvider =
    NotifierProvider<SubtitlePreferencesNotifier, SubtitlePreferencesViewState>(
      SubtitlePreferencesNotifier.new,
    );

/// Riverpod notifier orchestrating live text subtitle appearance preferences
/// (`SRT`/`VTT`) seeded synchronously from `startupPreferencesSnapshotProvider`.
final class SubtitlePreferencesNotifier
    extends Notifier<SubtitlePreferencesViewState> {
  @override
  SubtitlePreferencesViewState build() {
    final StartupPreferencesSnapshot? startupSnapshot = ref.watch(
      startupPreferencesSnapshotProvider,
    );
    if (startupSnapshot != null) {
      return SubtitlePreferencesViewState(
        preferences: startupSnapshot.subtitlePreferences,
        lastError: startupSnapshot.subtitlePreferencesRecoveryError,
      );
    }

    unawaited(Future<void>.microtask(loadSubtitlePreferences));
    return const SubtitlePreferencesViewState(
      preferences: SubtitleAppearancePreferences.defaults,
    );
  }

  /// Hydrates persisted [SubtitleAppearancePreferences] from
  /// [SubtitlePreferencesService].
  Future<void> loadSubtitlePreferences() async {
    final SubtitlePreferencesService service = ref.read(
      subtitlePreferencesServiceProvider,
    );
    final ObjectResult<SubtitleAppearancePreferences> result = await service
        .getSubtitlePreferences(const GetSubtitlePreferencesRequest());
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Persists a partial subtitle appearance update and updates listeners live.
  Future<void> updatePreferences(
    UpdateSubtitlePreferencesRequest request,
  ) async {
    state = state.copyWith(isUpdating: true);
    final SubtitlePreferencesService service = ref.read(
      subtitlePreferencesServiceProvider,
    );
    final ObjectResult<SubtitleAppearancePreferences> result = await service
        .updateSubtitlePreferences(request);
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Resets subtitle appearance preferences back to
  /// [SubtitleAppearancePreferences.defaults].
  Future<void> resetToDefaults() async {
    state = state.copyWith(isUpdating: true);
    final SubtitlePreferencesService service = ref.read(
      subtitlePreferencesServiceProvider,
    );
    final ObjectResult<SubtitleAppearancePreferences> result = await service
        .resetSubtitlePreferences(const ResetSubtitlePreferencesRequest());
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Dismisses any active non-blocking subtitle preferences error notice.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  void _applyResult(ObjectResult<SubtitleAppearancePreferences> result) {
    final SubtitleAppearancePreferences? resolvedPreferences = result.data;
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
                'SubtitlePreferencesService returned a failed result without '
                'a structured OpenfinError payload.',
          ),
      isUpdating: false,
    );
  }
}
