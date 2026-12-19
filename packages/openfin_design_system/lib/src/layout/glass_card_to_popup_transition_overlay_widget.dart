import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../components/surfaces/glass_surface_widget.dart';
import '../theme/openfin_theme_context_extension.dart';
import '../tokens/glass_surface_level.dart';
import '../tokens/openfin_motion.dart';
import '../tokens/openfin_radius.dart';
import '../tokens/openfin_spacing.dart';
import 'glass_detail_pane_header_widget.dart';

/// Reusable animated Glass barrier and card-to-popup morph overlay used by
/// `AdaptiveExpandableDetailScaffold` to present a selected detail subtree.
///
/// ### Motion, Layout & Accessibility Invariants
/// - **Card-to-Popup Morph**: When [originGlobalRect] is provided, converts the
///   tapped card's global coordinates into the overlay's local coordinate space
///   and smoothly interpolates the elevated `GlassSurfaceWidget` bounds from
///   the tapped card into the centered popup (and back on dismissal).
/// - **Null-Origin Fallback**: When [originGlobalRect] is `null` (for example
///   after deep-linking or keyboard navigation), animates with a centered
///   scale-and-fade entrance/exit.
/// - **Zero Early-Frame Overflow**: Wraps inner popup content inside `ClipRRect`
///   and an `OverflowBox` locked to the final target popup dimensions with an
///   opacity cross-fade (`Interval(0.25, 1.0)`) so narrow intermediate morph
///   frames never trigger `RenderFlex` overflow exceptions.
/// - **Reduced Motion**: Honors `context.isReducedMotionActive` by collapsing
///   durations to [OpenfinMotion.instant] and unmounting immediately on close.
final class GlassCardToPopupTransitionOverlayWidget extends StatefulWidget {
  /// Creates a [GlassCardToPopupTransitionOverlayWidget].
  const GlassCardToPopupTransitionOverlayWidget({
    required this.detail,
    required this.onCloseDetail,
    required this.closeDetailTooltip,
    this.detailTitle,
    this.closeDetailLabel,
    this.originGlobalRect,
    super.key,
  });

  /// Selected detail subtree, or `null` when dismissed.
  final Widget? detail;

  /// Callback invoked when the user taps the scrim barrier or Close button.
  final VoidCallback onCloseDetail;

  /// Localized accessibility tooltip for the Detail Close control.
  final String closeDetailTooltip;

  /// Optional localized title rendered in [GlassDetailPaneHeaderWidget].
  final String? detailTitle;

  /// Optional concise visible label beside the Detail Close icon.
  final String? closeDetailLabel;

  /// Optional global screen-space [Rect] of the card that triggered this popup.
  final Rect? originGlobalRect;

  @override
  State<GlassCardToPopupTransitionOverlayWidget> createState() =>
      _GlassCardToPopupTransitionOverlayWidgetState();
}

final class _GlassCardToPopupTransitionOverlayWidgetState
    extends State<GlassCardToPopupTransitionOverlayWidget>
    with SingleTickerProviderStateMixin {
  /// Scrim opacity dimming the Master surface behind the elevated Detail popup.
  static const double _barrierMaxAlpha = 0.56;

  /// Maximum logical width of the centered elevated Detail popup dialog.
  static const double _dialogMaxWidth = 520.0;

  /// Maximum viewport height fraction occupied by the elevated Detail popup.
  static const double _dialogMaxHeightFactor = 0.84;

  /// Initial scale applied during the centered fallback animation when no card
  /// origin rect is available.
  static const double _fallbackStartScale = 0.92;

  /// Curve interval over which the inner popup content fades in during the
  /// morph expansion (and fades out first during collapse).
  static const Interval _contentOpacityInterval = Interval(
    0.25,
    1.0,
    curve: Curves.easeOut,
  );

  late final AnimationController _animationController;
  bool _hasInitializedDependencies = false;

  // WHY: Retain the last non-null detail subtree and metadata while the
  // controller reverses so dismissal animates smoothly back to the origin card
  // instead of abruptly unmounting on the first frame after `detail` becomes
  // `null`.
  Widget? _retainedDetail;
  String? _retainedDetailTitle;
  String? _retainedCloseDetailLabel;
  Rect? _retainedOriginGlobalRect;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: OpenfinMotion.paneTransition,
      reverseDuration: OpenfinMotion.standard,
    )..addStatusListener(_handleAnimationStatusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool isReducedMotionActive = context.isReducedMotionActive;
    _animationController.duration = isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.paneTransition;
    _animationController.reverseDuration = isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.standard;

    if (!_hasInitializedDependencies) {
      _hasInitializedDependencies = true;
      if (widget.detail != null) {
        _syncRetainedDetailFromWidget();
        if (isReducedMotionActive) {
          _animationController.value = 1.0;
        } else {
          unawaited(_animationController.forward(from: 0.0));
        }
      }
    }
  }

  @override
  void didUpdateWidget(
    covariant GlassCardToPopupTransitionOverlayWidget oldWidget,
  ) {
    super.didUpdateWidget(oldWidget);
    final bool isReducedMotionActive = context.isReducedMotionActive;
    _animationController.duration = isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.paneTransition;
    _animationController.reverseDuration = isReducedMotionActive
        ? OpenfinMotion.instant
        : OpenfinMotion.standard;

    if (widget.detail != null) {
      _syncRetainedDetailFromWidget();
      if (oldWidget.detail == null) {
        if (isReducedMotionActive) {
          _animationController.value = 1.0;
        } else {
          unawaited(_animationController.forward(from: 0.0));
        }
      }
      return;
    }

    if (oldWidget.detail != null) {
      // WHY: Under Reduced Motion, skip the reverse collapse and unmount
      // immediately so motion-sensitive users never see a shrinking frame.
      if (isReducedMotionActive) {
        _animationController.value = 0.0;
        _clearRetainedDetail();
      } else {
        unawaited(_animationController.reverse());
      }
    }
  }

  void _syncRetainedDetailFromWidget() {
    _retainedDetail = widget.detail;
    _retainedDetailTitle = widget.detailTitle;
    _retainedCloseDetailLabel = widget.closeDetailLabel;
    _retainedOriginGlobalRect = widget.originGlobalRect;
  }

  void _clearRetainedDetail() {
    _retainedDetail = null;
    _retainedDetailTitle = null;
    _retainedCloseDetailLabel = null;
    _retainedOriginGlobalRect = null;
  }

  void _handleAnimationStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.dismissed &&
        widget.detail == null &&
        _retainedDetail != null) {
      setState(_clearRetainedDetail);
      return;
    }

    // WHY: `AnimationController` invokes value listeners on the final frame
    // before updating `status` to `AnimationStatus.completed`. Triggering a
    // rebuild on `completed` (and `reverse`) ensures the popup enables its
    // `BackdropFilter` immediately upon settling and disables it as soon as
    // dismissal starts.
    if (mounted &&
        (status == AnimationStatus.completed ||
            status == AnimationStatus.reverse)) {
      setState(() {});
    }
  }

  /// Converts [_retainedOriginGlobalRect] from global window coordinates into
  /// the local coordinate space of this overlay's [RenderBox].
  ///
  /// Returns `null` when no origin rect was captured or before the overlay has
  /// completed its first layout pass, triggering the centered scale-and-fade
  /// fallback safely.
  Rect? _resolveLocalOriginRect(BuildContext overlayContext) {
    final Rect? originGlobalRect = _retainedOriginGlobalRect;
    if (originGlobalRect == null) {
      return null;
    }
    final RenderObject? renderObject = overlayContext.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.attached ||
        !renderObject.hasSize) {
      return null;
    }
    final Offset localTopLeft = renderObject.globalToLocal(
      originGlobalRect.topLeft,
    );
    return localTopLeft & originGlobalRect.size;
  }

  @override
  void dispose() {
    _animationController
      ..removeStatusListener(_handleAnimationStatusChanged)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget? activeDetail = _retainedDetail;
    if (activeDetail == null) {
      return const SizedBox.shrink();
    }

    final bool isDismissing = widget.detail == null;
    final Color barrierBaseColor = context.openfinGlassTheme.canvasColor;
    final double dockBottomInset = context.openfinDockBottomInset;

    return RepaintBoundary(
      child: IgnorePointer(
        ignoring: isDismissing,
        child: LayoutBuilder(
          builder: (BuildContext overlayContext, BoxConstraints constraints) {
            final double availableWidth =
                (constraints.maxWidth - (OpenfinSpacing.medium * 2)).clamp(
                  0.0,
                  _dialogMaxWidth,
                );
            final double availableVerticalSpace =
                (constraints.maxHeight -
                        OpenfinSpacing.medium -
                        dockBottomInset)
                    .clamp(0.0, constraints.maxHeight);
            final double maxDialogHeight =
                constraints.maxHeight * _dialogMaxHeightFactor;
            final double targetHeight = availableVerticalSpace < maxDialogHeight
                ? availableVerticalSpace
                : maxDialogHeight;
            final double targetLeft =
                (constraints.maxWidth - availableWidth) / 2.0;
            final double targetTop =
                OpenfinSpacing.medium +
                ((availableVerticalSpace - targetHeight) / 2.0);
            final Rect targetRect = Rect.fromLTWH(
              targetLeft,
              targetTop,
              availableWidth,
              targetHeight,
            );

            final Widget staticPopupBody = SizedBox(
              width: targetRect.width,
              height: targetRect.height,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  GlassDetailPaneHeaderWidget(
                    title: _retainedDetailTitle,
                    closeLabel: _retainedCloseDetailLabel,
                    closeTooltip: widget.closeDetailTooltip,
                    onClose: widget.onCloseDetail,
                  ),
                  Expanded(child: activeDetail),
                ],
              ),
            );

            return AnimatedBuilder(
              animation: _animationController,
              child: staticPopupBody,
              builder: (BuildContext animatedContext, Widget? child) {
                final double rawProgress = _animationController.value;
                final double curvedProgress = OpenfinMotion.standardCurve
                    .transform(rawProgress);
                final double contentOpacity = _contentOpacityInterval.transform(
                  rawProgress,
                );
                final Rect? localOriginRect = _resolveLocalOriginRect(
                  overlayContext,
                );
                // WHY: Defer `BackdropFilter` until the morph animation settles
                // so the GPU never recomputes a full-screen blur every frame
                // while the popup rect is scaling and moving.
                final bool isPopupSettled =
                    _animationController.status == AnimationStatus.completed;

                // WHY: Locking the inner popup subtree inside an `OverflowBox`
                // sized to `targetRect.size` and clipping via `ClipRRect` keeps
                // the inner `Column` laid out at final dimensions during early
                // morph frames (`t = 0.0..0.3`), preventing transient
                // `RenderFlex` overflow errors while the card expands.
                final Widget popupSurface = GlassSurfaceWidget(
                  key: const ValueKey<String>(
                    'expandable_compact_detail_popup',
                  ),
                  level: GlassSurfaceLevel.elevated,
                  enableBlur: isPopupSettled,
                  borderRadius: OpenfinRadius.extraLarge,
                  child: ClipRRect(
                    borderRadius: OpenfinRadius.extraLarge,
                    child: OverflowBox(
                      minWidth: targetRect.width,
                      maxWidth: targetRect.width,
                      minHeight: targetRect.height,
                      maxHeight: targetRect.height,
                      alignment: Alignment.topCenter,
                      child: Opacity(opacity: contentOpacity, child: child),
                    ),
                  ),
                );

                final Rect interpolatedRect = localOriginRect != null
                    ? (Rect.lerp(localOriginRect, targetRect, curvedProgress) ??
                          targetRect)
                    : targetRect;

                return Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    GestureDetector(
                      key: const ValueKey<String>(
                        'expandable_compact_detail_barrier',
                      ),
                      behavior: HitTestBehavior.opaque,
                      onTap: widget.onCloseDetail,
                      child: ColoredBox(
                        color: barrierBaseColor.withValues(
                          alpha: _barrierMaxAlpha * curvedProgress,
                        ),
                      ),
                    ),
                    Positioned.fromRect(
                      rect: interpolatedRect,
                      child: localOriginRect != null
                          ? popupSurface
                          : Transform.scale(
                              scale:
                                  lerpDouble(
                                    _fallbackStartScale,
                                    1.0,
                                    curvedProgress,
                                  ) ??
                                  1.0,
                              child: Opacity(
                                opacity: curvedProgress,
                                child: popupSurface,
                              ),
                            ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }
}
