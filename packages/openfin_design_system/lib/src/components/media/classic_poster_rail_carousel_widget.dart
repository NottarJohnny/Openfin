import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_button_variant.dart';
import '../../tokens/openfin_breakpoint.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../feedback/glass_empty_state_widget.dart';
import '../feedback/glass_shimmer_scope_widget.dart';
import '../surfaces/glass_section_header_widget.dart';
import 'full_bleed_media_poster_card_widget.dart';
import 'full_bleed_media_poster_skeleton_card_widget.dart';
import 'media_carousel_contract.dart';
import 'media_carousel_item_data.dart';

/// Built-in Variant 1 of Openfin's injectable `MediaCarousel` component family:
/// **Classic Poster Rail (`2:3`)**.
///
/// Renders a dense horizontal scrolling rail of full-bleed `2:3` vertical
/// poster cards ([FullBleedMediaPosterCardWidget]) with zero `BackdropFilter`
/// layers, geometry-matched loading skeletons
/// ([FullBleedMediaPosterSkeletonCardWidget]), and a localized
/// [GlassEmptyStateWidget] when no items are present.
final class ClassicPosterRailCarouselWidget extends StatefulWidget {
  /// Creates a [ClassicPosterRailCarouselWidget] bound to [contract].
  const ClassicPosterRailCarouselWidget({required this.contract, super.key});

  /// Headless UI contract shared identically across all `MediaCarousel`
  /// variants.
  final MediaCarouselContract contract;

  @override
  State<ClassicPosterRailCarouselWidget> createState() =>
      _ClassicPosterRailCarouselWidgetState();
}

final class _ClassicPosterRailCarouselWidgetState
    extends State<ClassicPosterRailCarouselWidget> {
  /// Number of `2:3` skeleton cards displayed while `contract.isLoading` is
  /// `true`.
  static const int _skeletonItemCount = 4;

  /// Responsive poster card widths per [OpenfinBreakpoint].
  static const double _compactCardWidth = 136.0;
  static const double _mediumCardWidth = 152.0;
  static const double _expandedCardWidth = 168.0;

  /// Distance in logical pixels from the trailing scroll edge at which
  /// `onEndReached` is triggered.
  static const double _endReachedThreshold = 120.0;

  int _lastEndReachedItemCount = -1;

  @override
  void didUpdateWidget(covariant ClassicPosterRailCarouselWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int currentCount = widget.contract.items.length;
    final int previousCount = oldWidget.contract.items.length;
    if (currentCount < previousCount ||
        (oldWidget.contract.isLoading && !widget.contract.isLoading)) {
      _lastEndReachedItemCount = -1;
    }
  }

  double _resolveCardWidth(OpenfinBreakpoint breakpoint) {
    return switch (breakpoint) {
      OpenfinBreakpoint.compact => _compactCardWidth,
      OpenfinBreakpoint.medium => _mediumCardWidth,
      OpenfinBreakpoint.expanded => _expandedCardWidth,
    };
  }

  Rect? _resolveCardGlobalRect(BuildContext cardContext) {
    final RenderObject? renderObject = cardContext.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      return null;
    }
    final Offset globalTopLeft = renderObject.localToGlobal(Offset.zero);
    return globalTopLeft & renderObject.size;
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    final VoidCallback? onEndReached = widget.contract.onEndReached;
    if (onEndReached == null || widget.contract.isLoading) {
      return false;
    }
    final int currentItemCount = widget.contract.items.length;
    if (currentItemCount == 0 || _lastEndReachedItemCount == currentItemCount) {
      return false;
    }
    if (notification.metrics.extentAfter <= _endReachedThreshold) {
      _lastEndReachedItemCount = currentItemCount;
      onEndReached();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final MediaCarouselContract contract = widget.contract;
    final double cardWidth = _resolveCardWidth(context.openfinBreakpoint);
    // WHY: Full-bleed poster cards render title, subtitle, rating pill, and
    // availability badge inside the `2:3` poster frame, so the rail height is
    // strictly `cardWidth / posterAspectRatio` with zero external footer height.
    final double railHeight =
        cardWidth / FullBleedMediaPosterCardWidget.posterAspectRatio;

    final Widget? headerTrailing =
        contract.seeAllLabel != null && contract.onSeeAllPressed != null
        ? GlassActionButtonWidget(
            label: contract.seeAllLabel!,
            variant: GlassButtonVariant.ghost,
            onPressed: contract.onSeeAllPressed,
          )
        : null;

    return Column(
      key: const ValueKey<String>('classic_poster_rail_carousel'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: contract.sectionTitle,
          subtitle: contract.sectionSubtitle,
          trailing: headerTrailing,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        if (contract.isLoading)
          GlassShimmerScopeWidget(
            child: SizedBox(
              height: railHeight,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: _skeletonItemCount,
                separatorBuilder: (BuildContext _, int _) =>
                    const SizedBox(width: OpenfinSpacing.small),
                itemBuilder: (BuildContext _, int _) => SizedBox(
                  width: cardWidth,
                  child: const FullBleedMediaPosterSkeletonCardWidget(),
                ),
              ),
            ),
          )
        else if (contract.items.isEmpty)
          GlassEmptyStateWidget(
            icon: contract.emptyIcon,
            title: contract.emptyTitle,
            message: contract.emptyMessage,
          )
        else
          SizedBox(
            height: railHeight,
            child: NotificationListener<ScrollNotification>(
              onNotification: _handleScrollNotification,
              child: ListView.separated(
                key: contract.scrollStorageId != null
                    ? PageStorageKey<String>(
                        'classic_rail_${contract.scrollStorageId}',
                      )
                    : null,
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: contract.items.length,
                separatorBuilder: (BuildContext _, int _) =>
                    const SizedBox(width: OpenfinSpacing.small),
                itemBuilder: (BuildContext _, int itemIndex) {
                  final MediaCarouselItemData item = contract.items[itemIndex];
                  final void Function(
                    MediaCarouselItemData item,
                    Rect? sourceGlobalRect,
                  )?
                  onItemSelectedWithOrigin = contract.onItemSelectedWithOrigin;
                  final ValueChanged<MediaCarouselItemData>? onItemSelected =
                      contract.onItemSelected;
                  final bool hasSelectionHandler =
                      onItemSelectedWithOrigin != null ||
                      onItemSelected != null;

                  return SizedBox(
                    width: cardWidth,
                    child: Builder(
                      builder: (BuildContext cardContext) {
                        return FullBleedMediaPosterCardWidget(
                          key: ValueKey<String>('media_poster_card_${item.id}'),
                          title: item.title,
                          subtitle: item.subtitle,
                          imageUrl: item.imageUrl,
                          ratingLabel: item.ratingLabel,
                          statusBadgeLabel: item.badgeLabel,
                          statusBadgeTone: item.badgeTone,
                          fallbackIcon: item.fallbackIcon,
                          semanticLabel: item.effectiveSemanticLabel,
                          onPressed: hasSelectionHandler
                              ? () {
                                  if (onItemSelectedWithOrigin != null) {
                                    onItemSelectedWithOrigin(
                                      item,
                                      _resolveCardGlobalRect(cardContext),
                                    );
                                  } else {
                                    onItemSelected?.call(item);
                                  }
                                }
                              : null,
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }
}
