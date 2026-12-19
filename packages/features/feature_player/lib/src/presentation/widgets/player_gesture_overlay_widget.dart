import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

/// Transparent touch gesture surface mounted directly over the video frame
/// beneath the HUD controls.
///
/// ### Supported Gestures (All Disabled When [isControlsLocked] Is `true`)
/// - **Single tap**: toggles full Liquid Glass HUD visibility.
/// - **Double tap left/right**: seeks `-10s` / `+10s` (accumulating consecutive
///   taps without revealing the full HUD).
/// - **Vertical drag on left half**: adjusts session-local screen brightness
///   without revealing the full HUD, coalesced to ~30 Hz (`33 ms`) to avoid
///   flooding OS brightness/volume MethodChannels on 120 Hz touchscreens.
/// - **Vertical drag on right half**: adjusts device media volume without
///   revealing the full HUD, coalesced to ~30 Hz (`33 ms`).
/// - **Two-finger pinch**: pinch out (`scale > 1.15`) switches to
///   [PlayerVideoFitMode.cover]; pinch in (`scale < 0.85`) switches to
///   [PlayerVideoFitMode.contain].
final class PlayerGestureOverlayWidget extends StatefulWidget {
  /// Creates a [PlayerGestureOverlayWidget].
  const PlayerGestureOverlayWidget({
    required this.isControlsLocked,
    required this.onSingleTap,
    required this.onDoubleTapLeft,
    required this.onDoubleTapRight,
    required this.onVerticalSwipeStart,
    required this.onVerticalSwipeUpdate,
    required this.onVerticalSwipeEnd,
    required this.onPinchFitModeChanged,
    this.isRemoteCastMode = false,
    super.key,
  });

  /// Scale threshold above which a pinch-out switches to `Cover / Fill`.
  static const double _pinchOutThreshold = 1.15;

  /// Scale threshold below which a pinch-in switches to `Contain`.
  static const double _pinchInThreshold = 0.85;

  /// Vertical pixel travel representing a full `0.0 -> 1.0` brightness/volume
  /// sweep (`260dp`).
  static const double _fullRangeSwipePixels = 260.0;

  /// Throttle window (`33 ms`, ~30 Hz) coalescing high-rate pointer updates
  /// during vertical brightness/volume swipes into bounded platform IPCs.
  static const Duration verticalSwipeThrottleInterval = Duration(
    milliseconds: 33,
  );

  /// When `true`, all gestures are ignored cleanly.
  final bool isControlsLocked;

  /// When `true` (active Cast mode), disables pinch-to-zoom and left-side
  /// screen brightness drag while preserving right-side remote volume drag and
  /// double-tap `±10s` seek.
  final bool isRemoteCastMode;

  /// Invoked on a single tap on the video viewport.
  final VoidCallback onSingleTap;

  /// Invoked when the user double-taps the left half of the video viewport.
  final VoidCallback onDoubleTapLeft;

  /// Invoked when the user double-taps the right half of the video viewport.
  final VoidCallback onDoubleTapRight;

  /// Invoked when a vertical swipe starts (`isBrightness: true` for left half,
  /// `false` for right half).
  final ValueChanged<bool> onVerticalSwipeStart;

  /// Invoked continuously during a vertical swipe with `(isBrightness,
  /// normalizedDelta)`.
  final void Function(bool isBrightness, double normalizedDelta)
  onVerticalSwipeUpdate;

  /// Invoked when a vertical swipe ends.
  final VoidCallback onVerticalSwipeEnd;

  /// Invoked when a two-finger pinch crosses the Cover/Contain threshold.
  final ValueChanged<PlayerVideoFitMode> onPinchFitModeChanged;

  @override
  State<PlayerGestureOverlayWidget> createState() =>
      _PlayerGestureOverlayWidgetState();
}

final class _PlayerGestureOverlayWidgetState
    extends State<PlayerGestureOverlayWidget> {
  Offset? _lastDoubleTapDownPosition;
  bool? _activeVerticalSwipeIsBrightness;
  bool _isPinching = false;
  bool _hasCommittedPinchInGesture = false;
  double _pendingAccumulatedNormalizedDelta = 0.0;
  DateTime? _lastSwipeEmitAt;
  Timer? _swipeThrottleTimer;

  void _flushPendingVerticalSwipeDelta({
    required bool isBrightness,
    DateTime? timestamp,
  }) {
    _swipeThrottleTimer?.cancel();
    _swipeThrottleTimer = null;
    final double accumulatedDelta = _pendingAccumulatedNormalizedDelta;
    if (accumulatedDelta == 0.0) {
      return;
    }
    _pendingAccumulatedNormalizedDelta = 0.0;
    _lastSwipeEmitAt = timestamp ?? DateTime.now();
    widget.onVerticalSwipeUpdate(isBrightness, accumulatedDelta);
  }

  void _resetSwipeThrottleState() {
    _swipeThrottleTimer?.cancel();
    _swipeThrottleTimer = null;
    _pendingAccumulatedNormalizedDelta = 0.0;
    _lastSwipeEmitAt = null;
  }

  @override
  void dispose() {
    _resetSwipeThrottleState();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isControlsLocked) {
      return const SizedBox.expand();
    }

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double halfWidth = constraints.maxWidth / 2.0;

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onSingleTap,
          onDoubleTapDown: (TapDownDetails details) {
            _lastDoubleTapDownPosition = details.localPosition;
          },
          onDoubleTap: () {
            final Offset? tapPosition = _lastDoubleTapDownPosition;
            if (tapPosition == null) {
              return;
            }
            if (tapPosition.dx < halfWidth) {
              widget.onDoubleTapLeft();
            } else {
              widget.onDoubleTapRight();
            }
          },
          onScaleStart: (ScaleStartDetails details) {
            _hasCommittedPinchInGesture = false;
            _resetSwipeThrottleState();
            if (details.pointerCount >= 2) {
              _isPinching = true;
              _activeVerticalSwipeIsBrightness = null;
            } else {
              _isPinching = false;
              final bool isBrightness = details.localFocalPoint.dx < halfWidth;
              // WHY: During remote Cast playback, left-side local screen
              // brightness drag is disabled while right-side remote receiver
              // volume drag remains active.
              if (widget.isRemoteCastMode && isBrightness) {
                _activeVerticalSwipeIsBrightness = null;
                return;
              }
              _activeVerticalSwipeIsBrightness = isBrightness;
              widget.onVerticalSwipeStart(isBrightness);
            }
          },
          onScaleUpdate: (ScaleUpdateDetails details) {
            if (_isPinching || details.pointerCount >= 2) {
              _isPinching = true;
              final bool? outgoingSwipeIsBrightness =
                  _activeVerticalSwipeIsBrightness;
              if (outgoingSwipeIsBrightness != null) {
                _flushPendingVerticalSwipeDelta(
                  isBrightness: outgoingSwipeIsBrightness,
                );
                _resetSwipeThrottleState();
                _activeVerticalSwipeIsBrightness = null;
                widget.onVerticalSwipeEnd();
              }
              if (widget.isRemoteCastMode || _hasCommittedPinchInGesture) {
                return;
              }
              if (details.scale >=
                  PlayerGestureOverlayWidget._pinchOutThreshold) {
                _hasCommittedPinchInGesture = true;
                widget.onPinchFitModeChanged(PlayerVideoFitMode.cover);
              } else if (details.scale <=
                  PlayerGestureOverlayWidget._pinchInThreshold) {
                _hasCommittedPinchInGesture = true;
                widget.onPinchFitModeChanged(PlayerVideoFitMode.contain);
              }
              return;
            }

            final bool? isBrightness = _activeVerticalSwipeIsBrightness;
            if (isBrightness == null) {
              return;
            }
            final double dy = details.focalPointDelta.dy;
            if (dy == 0.0) {
              return;
            }
            // Swiping upward (negative dy) increases brightness/volume.
            final double normalizedDelta =
                -dy / PlayerGestureOverlayWidget._fullRangeSwipePixels;
            _pendingAccumulatedNormalizedDelta += normalizedDelta;

            // WHY: 120 Hz touchscreens emit up to 120 pointer updates/sec.
            // Coalescing deltas into a 33 ms (~30 Hz) window keeps feedback
            // smooth while cutting platform brightness/volume IPC traffic by 4x.
            final DateTime now = DateTime.now();
            final DateTime? lastEmitAt = _lastSwipeEmitAt;
            if (lastEmitAt == null ||
                now.difference(lastEmitAt) >=
                    PlayerGestureOverlayWidget.verticalSwipeThrottleInterval) {
              _flushPendingVerticalSwipeDelta(
                isBrightness: isBrightness,
                timestamp: now,
              );
            } else if (_swipeThrottleTimer == null) {
              final Duration remainingDelay =
                  PlayerGestureOverlayWidget.verticalSwipeThrottleInterval -
                  now.difference(lastEmitAt);
              _swipeThrottleTimer = Timer(remainingDelay, () {
                _swipeThrottleTimer = null;
                final bool? activeIsBrightness =
                    _activeVerticalSwipeIsBrightness;
                if (mounted && activeIsBrightness != null) {
                  _flushPendingVerticalSwipeDelta(
                    isBrightness: activeIsBrightness,
                  );
                }
              });
            }
          },
          onScaleEnd: (_) {
            final bool? activeIsBrightness = _activeVerticalSwipeIsBrightness;
            if (!_isPinching && activeIsBrightness != null) {
              // Flush any trailing accumulated delta before ending the gesture
              // so zero vertical travel is lost at lift-off.
              _flushPendingVerticalSwipeDelta(isBrightness: activeIsBrightness);
              widget.onVerticalSwipeEnd();
            }
            _resetSwipeThrottleState();
            _activeVerticalSwipeIsBrightness = null;
            _isPinching = false;
            _hasCommittedPinchInGesture = false;
          },
          child: const SizedBox.expand(),
        );
      },
    );
  }
}
