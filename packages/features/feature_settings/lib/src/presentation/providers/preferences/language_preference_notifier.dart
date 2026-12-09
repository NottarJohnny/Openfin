import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../state/language_preference_view_state.dart';
import '../bootstrap/startup_preferences_snapshot_provider.dart';
import 'language_preference_service_provider.dart';

/// Riverpod provider exposing reactive [LanguagePreferenceViewState] and live
/// language switching commands via [LanguagePreferenceNotifier].
final NotifierProvider<LanguagePreferenceNotifier, LanguagePreferenceViewState>
languagePreferenceProvider =
    NotifierProvider<LanguagePreferenceNotifier, LanguagePreferenceViewState>(
      LanguagePreferenceNotifier.new,
    );

/// Riverpod notifier orchestrating live **System / English / Français**
/// language updates and local persistence hydration.
final class LanguagePreferenceNotifier
    extends Notifier<LanguagePreferenceViewState> {
  @override
  LanguagePreferenceViewState build() {
    final StartupPreferencesSnapshot? startupSnapshot = ref.watch(
      startupPreferencesSnapshotProvider,
    );
    if (startupSnapshot != null) {
      // Seed Frame 1 synchronously from pre-first-frame bootstrap hydration so
      // persisted locales never flash the OS/default locale on launch.
      return LanguagePreferenceViewState(
        preference: startupSnapshot.languagePreference,
        lastError: startupSnapshot.languageRecoveryError,
      );
    }

    unawaited(Future<void>.microtask(loadLanguagePreference));
    return const LanguagePreferenceViewState(
      preference: OpenfinLanguagePreference.system,
    );
  }

  /// Hydrates the persisted [OpenfinLanguagePreference] from
  /// [LanguagePreferenceService].
  Future<void> loadLanguagePreference() async {
    final LanguagePreferenceService service = ref.read(
      languagePreferenceServiceProvider,
    );
    final ObjectResult<OpenfinLanguagePreference> result = await service
        .getLanguagePreference(const GetLanguagePreferenceRequest());
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Updates and persists the user's [languagePreference] live.
  Future<void> updateLanguagePreference(
    OpenfinLanguagePreference languagePreference,
  ) async {
    state = state.copyWith(isUpdating: true);
    final LanguagePreferenceService service = ref.read(
      languagePreferenceServiceProvider,
    );
    final ObjectResult<OpenfinLanguagePreference> result = await service
        .updateLanguagePreference(
          UpdateLanguagePreferenceRequest(
            languagePreference: languagePreference,
          ),
        );
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Resets the persisted language preference back to
  /// [OpenfinLanguagePreference.system].
  Future<void> resetToSystem() async {
    state = state.copyWith(isUpdating: true);
    final LanguagePreferenceService service = ref.read(
      languagePreferenceServiceProvider,
    );
    final ObjectResult<OpenfinLanguagePreference> result = await service
        .resetLanguagePreference(const ResetLanguagePreferenceRequest());
    if (!ref.mounted) {
      return;
    }
    _applyResult(result);
  }

  /// Dismisses any active non-blocking language storage notice.
  void dismissError() {
    state = state.copyWith(clearError: true);
  }

  void _applyResult(ObjectResult<OpenfinLanguagePreference> result) {
    final OpenfinLanguagePreference? resolvedPreference = result.data;
    if (result.isSuccess && resolvedPreference != null) {
      state = state.copyWith(
        preference: resolvedPreference,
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
                'LanguagePreferenceService returned a failed result without a '
                'structured OpenfinError payload.',
          ),
      isUpdating: false,
    );
  }
}
