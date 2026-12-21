import 'package:material_ui/material_ui.dart';

import 'media_detail_action_data.dart';
import 'media_detail_ambient_header_data.dart';
import 'media_detail_credits_section_data.dart';
import 'media_detail_episodes_section_data.dart';
import 'media_detail_language_pill_data.dart';
import 'media_detail_pill_data.dart';
import 'media_detail_secondary_action_data.dart';
import 'media_detail_version_selector_data.dart';

/// Pure-UI headless contract consumed by every injectable layout variant
/// registered under `ComponentSlotIds.mediaDetail` (such as
/// `StandardPosterMediaDetailWidget`).
///
/// Feature modules (`feature_library` and `feature_catalogue`) map their
/// source-specific domain state, localized strings, and live
/// `MediaDetailDisplayPreferences` into this contract so any detail layout
/// variant can be hot-swapped at runtime with zero feature coupling.
@immutable
final class MediaDetailContract {
  /// Creates an immutable [MediaDetailContract].
  MediaDetailContract({
    required this.title,
    required this.seeMoreLabel,
    required this.seeLessLabel,
    this.posterUrl,
    this.backdropUrl,
    this.fallbackIcon = Icons.movie_outlined,
    this.tagline,
    this.overview,
    this.resumeProgressFraction,
    this.resumeProgressSemanticsLabel,
    Iterable<MediaDetailPillData> primaryPills = const <MediaDetailPillData>[],
    Iterable<MediaDetailPillData> genrePills = const <MediaDetailPillData>[],
    Iterable<MediaDetailPillData> technicalPills =
        const <MediaDetailPillData>[],
    Iterable<MediaDetailLanguagePillData> audioLanguagePills =
        const <MediaDetailLanguagePillData>[],
    this.audioLanguagesSemanticsLabel,
    Iterable<MediaDetailLanguagePillData> subtitleLanguagePills =
        const <MediaDetailLanguagePillData>[],
    this.subtitleLanguagesSemanticsLabel,
    this.primaryAction,
    Iterable<MediaDetailActionData> secondaryLabeledActions =
        const <MediaDetailActionData>[],
    this.mediaVersionSelector,
    Iterable<MediaDetailSecondaryActionData> secondaryActions =
        const <MediaDetailSecondaryActionData>[],
    Iterable<Widget> trailingSlotActionWidgets = const <Widget>[],
    this.ambientTrailerHeader,
    this.feedbackBannerWidget,
    this.creditsSection,
    this.episodesSection,
  }) : primaryPills = List<MediaDetailPillData>.unmodifiable(primaryPills),
       genrePills = List<MediaDetailPillData>.unmodifiable(genrePills),
       technicalPills = List<MediaDetailPillData>.unmodifiable(technicalPills),
       audioLanguagePills = List<MediaDetailLanguagePillData>.unmodifiable(
         audioLanguagePills,
       ),
       subtitleLanguagePills = List<MediaDetailLanguagePillData>.unmodifiable(
         subtitleLanguagePills,
       ),
       secondaryLabeledActions = List<MediaDetailActionData>.unmodifiable(
         secondaryLabeledActions,
       ),
       secondaryActions = List<MediaDetailSecondaryActionData>.unmodifiable(
         secondaryActions,
       ),
       trailingSlotActionWidgets = List<Widget>.unmodifiable(
         trailingSlotActionWidgets,
       );

  /// Localized display title of the movie or series.
  final String title;

  /// Optional `2:3` poster image URL.
  final String? posterUrl;

  /// Optional `16:9` backdrop image URL for ambient tinting or future hero
  /// layout variants.
  final String? backdropUrl;

  /// Fallback artwork icon when [posterUrl] is absent or fails to load.
  final IconData fallbackIcon;

  /// Optional tagline displayed directly below the header when present.
  final String? tagline;

  /// Optional full synopsis rendered inside `CollapsibleSynopsisTextWidget`.
  final String? overview;

  /// Localized *"See more"* label for collapsible synopsis expansion.
  final String seeMoreLabel;

  /// Localized *"See less"* label for collapsible synopsis collapse.
  final String seeLessLabel;

  /// Optional normalized resume progress (`0.0 < value < 1.0`) displayed for
  /// partially watched Jellyfin movies.
  final double? resumeProgressFraction;

  /// Optional screen-reader label describing [resumeProgressFraction].
  final String? resumeProgressSemanticsLabel;

  /// Primary metadata pills (release year/range, runtime/seasons, rating,
  /// content rating, contextual status).
  final List<MediaDetailPillData> primaryPills;

  /// Dedicated subtle genre pills row.
  final List<MediaDetailPillData> genrePills;

  /// Technical video and audio quality pills (Jellyfin media streams).
  final List<MediaDetailPillData> technicalPills;

  /// Audio language pills (distinct from [subtitleLanguagePills]).
  final List<MediaDetailLanguagePillData> audioLanguagePills;

  /// Optional screen-reader group label for [audioLanguagePills].
  final String? audioLanguagesSemanticsLabel;

  /// Subtitle language pills (strictly separate from [audioLanguagePills]).
  final List<MediaDetailLanguagePillData> subtitleLanguagePills;

  /// Optional screen-reader group label for [subtitleLanguagePills].
  final String? subtitleLanguagesSemanticsLabel;

  /// Optional prominent labeled primary CTA rendered in the action bar.
  final MediaDetailActionData? primaryAction;

  /// Optional labeled secondary CTAs rendered beside [primaryAction] (for
  /// example **Watch Trailer**).
  final List<MediaDetailActionData> secondaryLabeledActions;

  /// Optional pre-launch physical version selector rendered when a movie
  /// exposes multiple Jellyfin `MediaSources` and playback is enabled.
  final MediaDetailVersionSelectorData? mediaVersionSelector;

  /// Icon-only secondary actions rendered beside [primaryAction].
  final List<MediaDetailSecondaryActionData> secondaryActions;

  /// Optional cross-module widgets injected via `UiSlotIds.mediaDetailActions`
  /// (for example Seerr *Open on Jellyfin*).
  final List<Widget> trailingSlotActionWidgets;

  /// Optional ambient background trailer header configuration rendered above
  /// the poster header when a trailer or backdrop is present.
  final MediaDetailAmbientHeaderData? ambientTrailerHeader;

  /// Optional inline feedback notice banner (for example playback placeholder
  /// or mutation error notice).
  final Widget? feedbackBannerWidget;

  /// Optional Extended Metadata & Credits section (Key Credits block and
  /// horizontal Cast rail) rendered below Synopsis/Pills and strictly before
  /// [episodesSection]; omitted with zero vertical gap when `null` or empty.
  final MediaDetailCreditsSectionData? creditsSection;

  /// Optional Series section containing seasons and episodes; `null` for
  /// movies.
  final MediaDetailEpisodesSectionData? episodesSection;
}
