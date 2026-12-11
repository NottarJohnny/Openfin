import '../../models/preferences/media_detail_display_preferences.dart';
import '../../requests/preferences/get_media_detail_preferences_request.dart';
import '../../requests/preferences/reset_media_detail_preferences_request.dart';
import '../../requests/preferences/update_media_detail_preferences_request.dart';
import '../../results/object_result.dart';

/// Core domain service contract for reading, updating, and resetting the 10
/// Media Detail metadata pill visibility preferences.
abstract interface class MediaDetailPreferencesService {
  /// Reads the active [MediaDetailDisplayPreferences].
  ///
  /// Returns `ResultStatus.partialSuccess` with safe defaults when persisted
  /// storage was corrupted and automatically recovered.
  Future<ObjectResult<MediaDetailDisplayPreferences>> getMediaDetailPreferences(
    GetMediaDetailPreferencesRequest request,
  );

  /// Applies a partial update to [MediaDetailDisplayPreferences] and persists
  /// the resulting configuration.
  ///
  /// Returns `ResultStatus.validationError` when [request.hasChanges] is
  /// `false`.
  Future<ObjectResult<MediaDetailDisplayPreferences>>
  updateMediaDetailPreferences(UpdateMediaDetailPreferencesRequest request);

  /// Resets all 10 metadata pill visibility toggles to `true`
  /// ([MediaDetailDisplayPreferences.defaults]).
  Future<ObjectResult<MediaDetailDisplayPreferences>>
  resetMediaDetailPreferences(ResetMediaDetailPreferencesRequest request);
}
