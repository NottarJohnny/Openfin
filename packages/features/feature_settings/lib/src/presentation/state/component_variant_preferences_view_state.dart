import 'package:flutter/foundation.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable Riverpod presentation state holding the user's persisted
/// [ComponentVariantPreferences], an optional non-blocking [lastError], and an
/// [isUpdating] transition flag.
@immutable
final class ComponentVariantPreferencesViewState {
  /// Creates a [ComponentVariantPreferencesViewState].
  const ComponentVariantPreferencesViewState({
    required this.preferences,
    this.lastError,
    this.isUpdating = false,
  });

  /// Persisted user overrides (`slotId -> variantId`).
  final ComponentVariantPreferences preferences;

  /// Optional structured error surfaced when loading or updating component
  /// variant preferences fails or recovers from corrupted storage.
  final OpenfinError? lastError;

  /// Indicates whether a component variant persistence mutation is in flight.
  final bool isUpdating;

  /// Returns a copy of this view state with updated fields.
  ComponentVariantPreferencesViewState copyWith({
    ComponentVariantPreferences? preferences,
    OpenfinError? lastError,
    bool clearError = false,
    bool? isUpdating,
  }) {
    return ComponentVariantPreferencesViewState(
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
    return other is ComponentVariantPreferencesViewState &&
        other.preferences == preferences &&
        other.lastError == lastError &&
        other.isUpdating == isUpdating;
  }

  @override
  int get hashCode => Object.hash(preferences, lastError, isUpdating);
}
