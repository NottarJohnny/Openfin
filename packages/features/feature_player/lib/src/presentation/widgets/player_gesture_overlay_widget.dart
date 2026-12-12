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
///   without revealing the full HUD.
/// - **Vertical drag on right half**: adjusts device media volume without
///   revealing the full HUD.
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
    super.key,
  });

  /// Scale threshold above which a pinch-out switches to `Cover / Fill`.
  static const double _pinchOutThreshold = 1.15;

  /// Scale threshold below which a pinch-in switches to `Contain`.
  static const double _pinchInThreshold = 0.85;

  /// Vertical pixel travel representing a full `0.0 -> 1.0` brightness/volume
  /// sweep (`260dp`).
  static const double _fullRangeSwipePixels = 260.0;

  /// When `true`, all gestures are ignored cleanly.
  final bool isControlsLocked;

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
            if (details.pointerCount >= 2) {
              _isPinching = true;
              _activeVerticalSwipeIsBrightness = null;
            } else {
              _isPinching = false;
              final bool isBrightness = details.localFocalPoint.dx < halfWidth;
              _activeVerticalSwipeIsBrightness = isBrightness;
              widget.onVerticalSwipeStart(isBrightness);
            }
          },
          onScaleUpdate: (ScaleUpdateDetails details) {
            if (_isPinching || details.pointerCount >= 2) {
              _isPinching = true;
              if (_activeVerticalSwipeIsBrightness != null) {
                _activeVerticalSwipeIsBrightness = null;
                widget.onVerticalSwipeEnd();
              }
              if (_hasCommittedPinchInGesture) {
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
            widget.onVerticalSwipeUpdate(isBrightness, normalizedDelta);
          },
          onScaleEnd: (_) {
            if (!_isPinching && _activeVerticalSwipeIsBrightness != null) {
              widget.onVerticalSwipeEnd();
            }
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
