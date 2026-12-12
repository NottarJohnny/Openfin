import 'package:material_ui/material_ui.dart';

import 'media_carousel_item_data.dart';

/// Immutable headless UI contract shared identically by every `MediaCarousel`
/// variant (`ClassicPosterRailCarouselWidget`,
/// `SpotlightBackdropCarouselWidget`, and any future carousel variants).
///
/// Guarantees strict functional and behavioral parity across visual variants:
/// swapping variants changes layout and artwork presentation only, while data
/// inputs, loading/empty states, pagination callbacks, and item selection
/// handlers remain 100% identical.
@immutable
final class MediaCarouselContract {
  /// Creates an immutable [MediaCarouselContract].
  const MediaCarouselContract({
    required this.sectionTitle,
    required this.items,
    required this.emptyTitle,
    required this.emptyMessage,
    this.sectionSubtitle,
    this.isLoading = false,
    this.emptyIcon = Icons.movie_filter_outlined,
    this.onItemSelected,
    this.onItemSelectedWithOrigin,
    this.onEndReached,
    this.seeAllLabel,
    this.onSeeAllPressed,
    this.scrollStorageId,
  });

  /// Localized heading displayed above the carousel.
  final String sectionTitle;

  /// Optional localized supporting caption displayed beneath [sectionTitle].
  final String? sectionSubtitle;

  /// Ordered list of media items rendered in the populated state.
  final List<MediaCarouselItemData> items;

  /// Whether the carousel is currently loading and should render geometry-
  /// matched skeleton cards (`2:3` posters vs `16:9` backdrops).
  final bool isLoading;

  /// Localized heading displayed inside `GlassEmptyStateWidget` when
  /// [isLoading] is `false` and [items] is empty.
  final String emptyTitle;

  /// Localized explanatory message displayed inside `GlassEmptyStateWidget`
  /// when [isLoading] is `false` and [items] is empty.
  final String emptyMessage;

  /// Leading icon displayed inside the empty-state medallion.
  final IconData emptyIcon;

  /// Callback invoked when the user activates any item card in the carousel.
  final ValueChanged<MediaCarouselItemData>? onItemSelected;

  /// Optional callback invoked with both the tapped [MediaCarouselItemData] and
  /// the card's global screen-space [Rect] (when available) so hosts can drive
  /// card-to-popup morph transitions.
  ///
  /// When provided, carousel variants invoke [onItemSelectedWithOrigin] instead
  /// of [onItemSelected]. Existing callers supplying only [onItemSelected]
  /// remain 100% backward-compatible.
  final void Function(MediaCarouselItemData item, Rect? sourceGlobalRect)?
  onItemSelectedWithOrigin;

  /// Optional callback invoked when the user scrolls near the end of [items]
  /// (for incremental pagination in downstream media libraries).
  final VoidCallback? onEndReached;

  /// Optional localized label for a trailing **See All** header action.
  final String? seeAllLabel;

  /// Optional callback invoked when the user taps the trailing **See All**
  /// header action.
  final VoidCallback? onSeeAllPressed;

  /// Optional stable identifier used to derive a `PageStorageKey` so the
  /// carousel preserves its horizontal scroll offset across tab or
  /// Master-Detail transitions.
  final String? scrollStorageId;
}
