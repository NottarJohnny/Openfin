import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../showcase/showcase_media_item.dart';
import '../../showcase/showcase_media_status.dart';

/// Scrollable Master list of zero-blur [GlassCardWidget] media entries with an
/// offline-preview informational header and automatic Floating Glass Dock
/// bottom clearance.
final class ShowcaseMediaMasterListWidget extends StatelessWidget {
  /// Creates a [ShowcaseMediaMasterListWidget].
  const ShowcaseMediaMasterListWidget({
    required this.title,
    required this.subtitle,
    required this.items,
    required this.selectedItemId,
    required this.requestedItemIds,
    required this.isCatalogueTab,
    required this.onItemSelected,
    super.key,
  });

  /// Single-occurrence poster thumbnail size for Master media cards.
  static const double _posterThumbnailSize = 56.0;

  /// Localized Master pane heading.
  final String title;

  /// Localized Master pane subheading.
  final String subtitle;

  /// Ordered curated showcase items rendered in the Master list.
  final List<ShowcaseMediaItem> items;

  /// Currently selected item ID (highlighted with active accent border).
  final String? selectedItemId;

  /// Set of Catalogue item IDs locally marked as requested.
  final Set<String> requestedItemIds;

  /// Whether this list renders Catalogue discovery items (allowing dynamic
  /// request-state overrides).
  final bool isCatalogueTab;

  /// Callback invoked when the user taps an item card.
  final ValueChanged<ShowcaseMediaItem> onItemSelected;

  @override
  Widget build(BuildContext context) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final double bottomDockInset = context.openfinDockBottomInset;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: title,
          subtitle: subtitle,
          trailing: GlassStatusBadgeWidget(
            label: localizations.showcaseOfflinePreviewBadge,
            tone: GlassStatusTone.info,
            icon: Icons.cloud_off_rounded,
          ),
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        Text(
          localizations.showcaseOfflinePreviewCaption,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        for (final ShowcaseMediaItem mediaItem in items) ...<Widget>[
          _buildMediaCard(
            context: context,
            localizations: localizations,
            mediaItem: mediaItem,
          ),
          const SizedBox(height: OpenfinSpacing.small),
        ],
      ],
    );
  }

  Widget _buildMediaCard({
    required BuildContext context,
    required OpenfinMobileLocalizations localizations,
    required ShowcaseMediaItem mediaItem,
  }) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final bool isSelected = mediaItem.id == selectedItemId;
    final ShowcaseMediaStatus effectiveStatus = _resolveEffectiveStatus(
      mediaItem,
    );
    final ({String label, GlassStatusTone tone}) statusBadge =
        _resolveStatusBadge(
          localizations: localizations,
          status: effectiveStatus,
        );
    final Color thumbnailForegroundColor =
        OpenfinContrastResolver.selectAccessibleForegroundColor(
          mediaItem.primaryArtworkColor,
        );

    return GlassCardWidget(
      isSelected: isSelected,
      tintColor: isSelected ? mediaItem.primaryArtworkColor : null,
      semanticsLabel: '${mediaItem.title}, ${statusBadge.label}',
      onTap: () => onItemSelected(mediaItem),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: _posterThumbnailSize,
            height: _posterThumbnailSize,
            decoration: BoxDecoration(
              borderRadius: OpenfinRadius.medium,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[
                  mediaItem.primaryArtworkColor,
                  mediaItem.secondaryArtworkColor,
                ],
              ),
            ),
            child: Icon(
              mediaItem.icon,
              color: thumbnailForegroundColor,
              size: OpenfinSpacing.standardIconSize,
            ),
          ),
          const SizedBox(width: OpenfinSpacing.small),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  mediaItem.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.titleMedium?.copyWith(
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: OpenfinSpacing.extraExtraSmall),
                Text(
                  mediaItem.metadataLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: OpenfinSpacing.extraSmall),
                Wrap(
                  spacing: OpenfinSpacing.extraSmall,
                  runSpacing: OpenfinSpacing.extraExtraSmall,
                  children: <Widget>[
                    GlassStatusBadgeWidget(
                      label: statusBadge.label,
                      tone: statusBadge.tone,
                    ),
                    if (mediaItem.specBadges.isNotEmpty)
                      GlassStatusBadgeWidget(label: mediaItem.specBadges.first),
                  ],
                ),
                if (mediaItem.watchProgress != null &&
                    mediaItem.watchProgress! > 0.0) ...<Widget>[
                  const SizedBox(height: OpenfinSpacing.extraSmall),
                  GlassProgressBarWidget(
                    progress: mediaItem.watchProgress!,
                    semanticsLabel: localizations.showcaseWatchProgressLabel(
                      (mediaItem.watchProgress! * 100).round(),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: OpenfinSpacing.extraExtraSmall),
          Icon(
            Icons.chevron_right_rounded,
            color: colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  ShowcaseMediaStatus _resolveEffectiveStatus(ShowcaseMediaItem mediaItem) {
    if (!isCatalogueTab || mediaItem.status == ShowcaseMediaStatus.available) {
      return mediaItem.status;
    }
    return requestedItemIds.contains(mediaItem.id)
        ? ShowcaseMediaStatus.requested
        : ShowcaseMediaStatus.notRequested;
  }

  ({String label, GlassStatusTone tone}) _resolveStatusBadge({
    required OpenfinMobileLocalizations localizations,
    required ShowcaseMediaStatus status,
  }) {
    return switch (status) {
      ShowcaseMediaStatus.available => (
        label: localizations.showcaseStatusAvailable,
        tone: GlassStatusTone.positive,
      ),
      ShowcaseMediaStatus.requested => (
        label: localizations.showcaseStatusRequested,
        tone: GlassStatusTone.warning,
      ),
      ShowcaseMediaStatus.notRequested => (
        label: localizations.showcaseStatusNotRequested,
        tone: GlassStatusTone.neutral,
      ),
      ShowcaseMediaStatus.continueWatching => (
        label: localizations.showcaseStatusContinueWatching,
        tone: GlassStatusTone.primary,
      ),
      ShowcaseMediaStatus.watched => (
        label: localizations.showcaseStatusWatched,
        tone: GlassStatusTone.positive,
      ),
      ShowcaseMediaStatus.inProgress => (
        label: localizations.showcaseStatusInProgress,
        tone: GlassStatusTone.info,
      ),
    };
  }
}
