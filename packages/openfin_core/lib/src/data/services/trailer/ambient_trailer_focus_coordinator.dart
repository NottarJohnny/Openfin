import 'dart:async';

/// Pure-Dart broadcast coordinator allowing top-level navigation transitions
/// (Floating Glass Dock tab switches, `/player` launches, and `/trailer`
/// launches) to immediately suspend all active ambient background trailers.
final class AmbientTrailerFocusCoordinator {
  /// Creates an [AmbientTrailerFocusCoordinator].
  AmbientTrailerFocusCoordinator();

  final StreamController<void> _focusLostController =
      StreamController<void>.broadcast();

  bool _isDisposed = false;

  /// Broadcast stream emitting an event whenever ambient trailer surfaces lose
  /// foreground navigation focus and must pause immediately.
  Stream<void> get focusLostStream => _focusLostController.stream;

  /// Notifies all listening ambient trailer controllers that another top-level
  /// destination or fullscreen player has taken focus.
  void notifyFocusLost() {
    if (_isDisposed || _focusLostController.isClosed) {
      return;
    }
    _focusLostController.add(null);
  }

  /// Releases the underlying broadcast stream controller.
  Future<void> dispose() async {
    if (_isDisposed) {
      return;
    }
    _isDisposed = true;
    await _focusLostController.close();
  }
}
