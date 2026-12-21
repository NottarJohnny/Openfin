import 'package:meta/meta.dart';

import '../../results/result_action_type.dart';
import '../base/base_request.dart';

/// Partial update request contract for toggling one or more of the 13 Media
/// Detail metadata pill and Extended Metadata & Credits visibility preferences.
///
/// At least one optional field must be non-null ([hasChanges] must be `true`);
/// otherwise `MediaDetailPreferencesService` returns a
/// `ResultStatus.validationError` failure carrying
/// `OpenfinErrorCodes.emptyMediaDetailPreferencesUpdate`.
@immutable
final class UpdateMediaDetailPreferencesRequest extends BaseRequest {
  /// Creates an [UpdateMediaDetailPreferencesRequest].
  const UpdateMediaDetailPreferencesRequest({
    this.showReleaseYear,
    this.showRuntimeOrSeasons,
    this.showRating,
    this.showContentRating,
    this.showStatus,
    this.showGenres,
    this.showVideoQuality,
    this.showAudioQuality,
    this.showAudioLanguages,
    this.showSubtitleLanguages,
    this.showCreditsCrew,
    this.showCreditsStudios,
    this.showCreditsCast,
    super.correlationId,
    super.serverId,
  }) : super(actionType: ResultActionType.update);

  /// Optional updated visibility for the release year / year range pill.
  final bool? showReleaseYear;

  /// Optional updated visibility for the runtime / season count pill.
  final bool? showRuntimeOrSeasons;

  /// Optional updated visibility for the community / TMDB rating pill.
  final bool? showRating;

  /// Optional updated visibility for the content rating pill.
  final bool? showContentRating;

  /// Optional updated visibility for the contextual status pill.
  final bool? showStatus;

  /// Optional updated visibility for the genres pill row.
  final bool? showGenres;

  /// Optional updated visibility for the Jellyfin video quality badges.
  final bool? showVideoQuality;

  /// Optional updated visibility for the Jellyfin audio quality badges.
  final bool? showAudioQuality;

  /// Optional updated visibility for the audio language pills.
  final bool? showAudioLanguages;

  /// Optional updated visibility for the subtitle language pills.
  final bool? showSubtitleLanguages;

  /// Optional updated visibility for Directors / Creators & Writers rows.
  final bool? showCreditsCrew;

  /// Optional updated visibility for Studios & Networks rows.
  final bool? showCreditsStudios;

  /// Optional updated visibility for the horizontal Cast rail.
  final bool? showCreditsCast;

  /// Returns `true` when at least one preference field is explicitly provided.
  bool get hasChanges =>
      showReleaseYear != null ||
      showRuntimeOrSeasons != null ||
      showRating != null ||
      showContentRating != null ||
      showStatus != null ||
      showGenres != null ||
      showVideoQuality != null ||
      showAudioQuality != null ||
      showAudioLanguages != null ||
      showSubtitleLanguages != null ||
      showCreditsCrew != null ||
      showCreditsStudios != null ||
      showCreditsCast != null;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is UpdateMediaDetailPreferencesRequest &&
        other.showReleaseYear == showReleaseYear &&
        other.showRuntimeOrSeasons == showRuntimeOrSeasons &&
        other.showRating == showRating &&
        other.showContentRating == showContentRating &&
        other.showStatus == showStatus &&
        other.showGenres == showGenres &&
        other.showVideoQuality == showVideoQuality &&
        other.showAudioQuality == showAudioQuality &&
        other.showAudioLanguages == showAudioLanguages &&
        other.showSubtitleLanguages == showSubtitleLanguages &&
        other.showCreditsCrew == showCreditsCrew &&
        other.showCreditsStudios == showCreditsStudios &&
        other.showCreditsCast == showCreditsCast &&
        other.correlationId == correlationId &&
        other.serverId == serverId;
  }

  @override
  int get hashCode => Object.hash(
    showReleaseYear,
    showRuntimeOrSeasons,
    showRating,
    showContentRating,
    showStatus,
    showGenres,
    showVideoQuality,
    showAudioQuality,
    showAudioLanguages,
    showSubtitleLanguages,
    showCreditsCrew,
    showCreditsStudios,
    showCreditsCast,
    correlationId,
    serverId,
  );

  @override
  String toString() {
    return 'UpdateMediaDetailPreferencesRequest('
        'showReleaseYear: $showReleaseYear, '
        'showRuntimeOrSeasons: $showRuntimeOrSeasons, '
        'showRating: $showRating, '
        'showContentRating: $showContentRating, '
        'showStatus: $showStatus, '
        'showGenres: $showGenres, '
        'showVideoQuality: $showVideoQuality, '
        'showAudioQuality: $showAudioQuality, '
        'showAudioLanguages: $showAudioLanguages, '
        'showSubtitleLanguages: $showSubtitleLanguages, '
        'showCreditsCrew: $showCreditsCrew, '
        'showCreditsStudios: $showCreditsStudios, '
        'showCreditsCast: $showCreditsCast'
        ')';
  }
}
