import '../../models/preferences/subtitle_appearance_preferences.dart';
import '../../requests/preferences/get_subtitle_preferences_request.dart';
import '../../requests/preferences/reset_subtitle_preferences_request.dart';
import '../../requests/preferences/update_subtitle_preferences_request.dart';
import '../../results/object_result.dart';

/// Core domain contract for persisting and managing text subtitle appearance
/// preferences (`SRT`/`VTT`).
abstract interface class SubtitlePreferencesService {
  /// Loads the persisted [SubtitleAppearancePreferences], recovering cleanly to
  /// [SubtitleAppearancePreferences.defaults] with `ResultStatus.partialSuccess`
  /// if local storage is corrupted.
  Future<ObjectResult<SubtitleAppearancePreferences>> getSubtitlePreferences(
    GetSubtitlePreferencesRequest request,
  );

  /// Applies one or more field updates from [request] and persists the result.
  ///
  /// Returns `ResultStatus.validationError` when [request] contains no changes
  /// or supplies out-of-range values.
  Future<ObjectResult<SubtitleAppearancePreferences>> updateSubtitlePreferences(
    UpdateSubtitlePreferencesRequest request,
  );

  /// Resets subtitle appearance preferences back to
  /// [SubtitleAppearancePreferences.defaults].
  Future<ObjectResult<SubtitleAppearancePreferences>> resetSubtitlePreferences(
    ResetSubtitlePreferencesRequest request,
  );
}
