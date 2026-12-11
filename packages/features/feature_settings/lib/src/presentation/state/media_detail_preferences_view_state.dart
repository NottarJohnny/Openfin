import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable Riverpod presentation state exposing the active
/// [MediaDetailDisplayPreferences], optional non-blocking [lastError], and
/// [isUpdating] status.
@immutable
final class MediaDetailPreferencesViewState {
  /// Creates a [MediaDetailPreferencesViewState].
  const MediaDetailPreferencesViewState({
    required this.preferences,
    this.lastError,
    this.isUpdating = false,
  });

  /// Active visibility toggles for the 10 Media Detail metadata pill families.
  final MediaDetailDisplayPreferences preferences;

  /// Optional structured error surfaced on storage corruption or write failure.
  final OpenfinError? lastError;

  /// Whether a display preference persistence update is currently in progress.
  final bool isUpdating;

  /// Returns a copy of this view state with updated fields.
  MediaDetailPreferencesViewState copyWith({
    MediaDetailDisplayPreferences? preferences,
    OpenfinError? lastError,
    bool clearError = false,
    bool? isUpdating,
  }) {
    return MediaDetailPreferencesViewState(
      preferences: preferences ?? this.preferences,
      lastError: clearError ? null : (lastError ?? this.lastError),
      isUpdating: isUpdating ?? this.isUpdating,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaDetailPreferencesViewState &&
        other.preferences == preferences &&
        other.lastError == lastError &&
        other.isUpdating == isUpdating;
  }

  @override
  int get hashCode => Object.hash(preferences, lastError, isUpdating);
}
