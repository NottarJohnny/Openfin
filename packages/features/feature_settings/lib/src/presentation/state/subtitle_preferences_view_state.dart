import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable presentation state for text subtitle appearance preferences
/// (`SRT`/`VTT`) managed by `SubtitlePreferencesNotifier`.
@immutable
final class SubtitlePreferencesViewState {
  /// Creates a [SubtitlePreferencesViewState].
  const SubtitlePreferencesViewState({
    required this.preferences,
    this.isUpdating = false,
    this.lastError,
  });

  /// Active text subtitle appearance preferences.
  final SubtitleAppearancePreferences preferences;

  /// Whether a local persistence update or reset is currently in progress.
  final bool isUpdating;

  /// Optional non-blocking storage recovery or write error notice.
  final OpenfinError? lastError;

  /// Returns a copy of this state with selectively overridden fields.
  SubtitlePreferencesViewState copyWith({
    SubtitleAppearancePreferences? preferences,
    bool? isUpdating,
    OpenfinError? lastError,
    bool clearError = false,
  }) {
    return SubtitlePreferencesViewState(
      preferences: preferences ?? this.preferences,
      isUpdating: isUpdating ?? this.isUpdating,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SubtitlePreferencesViewState &&
        other.preferences == preferences &&
        other.isUpdating == isUpdating &&
        other.lastError == lastError;
  }

  @override
  int get hashCode => Object.hash(preferences, isUpdating, lastError);
}
