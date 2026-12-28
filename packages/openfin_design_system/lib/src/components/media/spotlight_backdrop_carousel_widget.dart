import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/glass_button_variant.dart';
import '../../tokens/openfin_motion.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../feedback/glass_empty_state_widget.dart';
import '../feedback/glass_shimmer_scope_widget.dart';
import '../surfaces/glass_section_header_widget.dart';
import 'media_carousel_contract.dart';
import 'media_carousel_item_data.dart';
import 'media_spotlight_backdrop_card_widget.dart';
import 'media_spotlight_skeleton_card_widget.dart';

/// Built-in Variant 2 of Openfin's injectable `MediaCarousel` component family:
/// **Spotlight Backdrop Carousel (`16:9`)**.
///
/// Renders compact `16:9` cinematic backdrop cards
/// ([MediaSpotlightBackdropCardWidget]) inside a snapping [PageView] whose
/// `viewportFraction` is computed dynamically from available width so multiple
/// compact cards fit cleanly across tablets and desktop viewports while
/// preserving crisp `16:9` proportions and peeking on mobile.
final class SpotlightBackdropCarouselWidget extends StatefulWidget {
  /// Creates a [SpotlightBackdropCarouselWidget] bound to [contract].
  const SpotlightBackdropCarouselWidget({required this.contract, super.key});

  /// Headless UI contract shared identically across all `MediaCarousel`
  /// variants.
  final MediaCarouselContract contract;

  @override
  State<SpotlightBackdropCarouselWidget> createState() =>
      _SpotlightBackdropCarouselWidgetState();
}

final class _SpotlightBackdropCarouselWidgetState
    extends State<SpotlightBackdropCarouselWidget> {
  /// Number of `16:9` skeleton cards rendered while `contract.isLoading` is
  /// `true`.
  static const int _skeletonItemCount = 3;

  /// Target fraction of available width used on narrow mobile viewports before
  /// clamping into `[_minimumCardWidth, _maximumCardWidth]`.
  static const double _compactTargetWidthFactor = 0.78;

  /// Lower and upper width bounds for compact `16:9` spotlight cards so cards
  /// remain legible on narrow phones and stay compact (`<= 260dp`) on tablets
  /// and desktop screens (halving the previous `520dp` tablet width).
  static const double _minimumCardWidth = 220.0;
  static const double _maximumCardWidth = 260.0;

  /// Minimum card height (`132dp`) keeping `260dp` cards at crisp `16:9`
  /// (`~146.25dp`) while preventing badge/title clipping on narrow phones.
  static const double _minimumCardHeight = 132.0;

  /// Minimum delta required before recreating [PageController] on viewport
  /// resize so sub-pixel layout jitter never resets scroll momentum.
  static const double _viewportFractionEpsilon = 0.001;

  PageController? _pageController;
  double? _activeViewportFraction;
  int _activePageIndex = 0;
  int _lastEndReachedItemCount = -1;

  @override
  void didUpdateWidget(covariant SpotlightBackdropCarouselWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final int currentCount = widget.contract.items.length;
    final int previousCount = oldWidget.contract.items.length;
    if (currentCount < previousCount ||
        (oldWidget.contract.isLoading && !widget.contract.isLoading)) {
      _lastEndReachedItemCount = -1;
    }
    if (currentCount == 0) {
      _activePageIndex = 0;
    } else if (_activePageIndex >= currentCount) {
      _activePageIndex = currentCount - 1;
    }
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

  /// Lazily initializes or recreates [_pageController] when the dynamic
  /// [viewportFraction] changes beyond [_viewportFractionEpsilon] while
  /// preserving [_activePageIndex].
  PageController _ensurePageController(double viewportFraction) {
    if (_pageController != null &&
        _activeViewportFraction != null &&
        (_activeViewportFraction! - viewportFraction).abs() <
            _viewportFractionEpsilon) {
      return _pageController!;
    }
    _pageController?.dispose();
    _activeViewportFraction = viewportFraction;
    final int clampedInitialPage = widget.contract.items.isEmpty
        ? 0
        : _activePageIndex.clamp(0, widget.contract.items.length - 1);
    _pageController = PageController(
      initialPage: clampedInitialPage,
      viewportFraction: viewportFraction,
    );
    return _pageController!;
  }

  void _handlePageChanged(int newPageIndex) {
    setState(() {
      _activePageIndex = newPageIndex;
    });
    final VoidCallback? onEndReached = widget.contract.onEndReached;
    final int itemCount = widget.contract.items.length;
    if (onEndReached != null &&
        itemCount > 0 &&
        newPageIndex >= itemCount - 1 &&
        _lastEndReachedItemCount != itemCount) {
      _lastEndReachedItemCount = itemCount;
      onEndReached();
    }
  }

  void _handleCardFocused(int itemIndex) {
    if (!mounted || itemIndex == _activePageIndex) {
      return;
    }
    setState(() {
      _activePageIndex = itemIndex;
    });
    final PageController? controller = _pageController;
    if (controller == null || !controller.hasClients) {
      return;
    }
    if (context.isReducedMotionActive) {
      controller.jumpToPage(itemIndex);
      return;
    }
    unawaited(
      controller.animateToPage(
        itemIndex,
        duration: OpenfinMotion.standard,
        curve: OpenfinMotion.standardCurve,
      ),
    );
  }

  @override
  void dispose() {
    _pageController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final MediaCarouselContract contract = widget.contract;

    final Widget? headerTrailing =
        contract.seeAllLabel != null && contract.onSeeAllPressed != null
        ? GlassActionButtonWidget(
            label: contract.seeAllLabel!,
            variant: GlassButtonVariant.ghost,
            onPressed: contract.onSeeAllPressed,
          )
        : null;

    return Column(
      key: const ValueKey<String>('spotlight_backdrop_carousel'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassSectionHeaderWidget(
          title: contract.sectionTitle,
          subtitle: contract.sectionSubtitle,
          trailing: headerTrailing,
        ),
        const SizedBox(height: OpenfinSpacing.small),
        if (!contract.isLoading && contract.items.isEmpty)
          GlassEmptyStateWidget(
            icon: contract.emptyIcon,
            title: contract.emptyTitle,
            message: contract.emptyMessage,
          )
        else
          LayoutBuilder(
            builder: (BuildContext _, BoxConstraints constraints) {
              final double availableWidth = constraints.maxWidth.isFinite
                  ? constraints.maxWidth
                  : MediaQuery.sizeOf(context).width;
              final double targetCardWidth =
                  (availableWidth * _compactTargetWidthFactor).clamp(
                    _minimumCardWidth,
                    _maximumCardWidth,
                  );
              final double cardWidth = targetCardWidth > availableWidth
                  ? availableWidth
                  : targetCardWidth;
              final double cardHeight =
                  (cardWidth /
                          MediaSpotlightBackdropCardWidget.backdropAspectRatio)
                      .clamp(_minimumCardHeight, double.infinity);

              // WHY: Computing `viewportFraction` dynamically from the capped
              // compact `cardWidth` keeps each snapped `PageView` card at
              // `~220–260dp` across phones, tablets, and desktop screens
              // instead of stretching cards to `520dp` on wider viewports.
              final double dynamicViewportFraction = availableWidth > 0
                  ? ((cardWidth + OpenfinSpacing.small) / availableWidth).clamp(
                      0.1,
                      1.0,
                    )
                  : 1.0;

              if (contract.isLoading) {
                return GlassShimmerScopeWidget(
                  child: SizedBox(
                    height: cardHeight,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: _skeletonItemCount,
                      separatorBuilder: (BuildContext _, int _) =>
                          const SizedBox(width: OpenfinSpacing.small),
                      itemBuilder: (BuildContext _, int _) =>
                          MediaSpotlightSkeletonCardWidget(
                            width: cardWidth,
                            height: cardHeight,
                          ),
                    ),
                  ),
                );
              }

              final PageController pageController = _ensurePageController(
                dynamicViewportFraction,
              );
              return SizedBox(
                height: cardHeight,
                child: PageView.builder(
                  key: contract.scrollStorageId != null
                      ? PageStorageKey<String>(
                          'spotlight_rail_${contract.scrollStorageId}',
                        )
                      : null,
                  controller: pageController,
                  padEnds: false,
                  physics: const BouncingScrollPhysics(),
                  itemCount: contract.items.length,
                  onPageChanged: _handlePageChanged,
                  itemBuilder: (BuildContext _, int itemIndex) {
                    final MediaCarouselItemData item =
                        contract.items[itemIndex];
                    final void Function(
                      MediaCarouselItemData item,
                      Rect? sourceGlobalRect,
                    )?
                    onItemSelectedWithOrigin =
                        contract.onItemSelectedWithOrigin;
                    final ValueChanged<MediaCarouselItemData>? onItemSelected =
                        contract.onItemSelected;
                    final bool hasSelectionHandler =
                        onItemSelectedWithOrigin != null ||
                        onItemSelected != null;

                    return Padding(
                      padding: const EdgeInsets.only(
                        right: OpenfinSpacing.small,
                      ),
                      child: Builder(
                        builder: (BuildContext cardContext) {
                          return MediaSpotlightBackdropCardWidget(
                            item: item,
                            isFocused: itemIndex == _activePageIndex,
                            onFocusChange: (bool isFocused) {
                              if (isFocused) {
                                _handleCardFocused(itemIndex);
                              }
                            },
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
              );
            },
          ),
      ],
    );
  }
}
