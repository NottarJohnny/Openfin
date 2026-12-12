import 'package:material_ui/material_ui.dart';

/// Imperative controller allowing parent widgets (such as an episode card's
/// long-press gesture) to open, close, or toggle a
/// `GlassAnchoredPopoverTriggerWidget` programmatically.
final class GlassAnchoredPopoverController extends ChangeNotifier {
  /// Creates a [GlassAnchoredPopoverController] initially in the closed state.
  GlassAnchoredPopoverController();

  bool _isOpen = false;

  /// Whether the controlled popover overlay is currently open.
  bool get isOpen => _isOpen;

  /// Requests the attached popover to open.
  void open() {
    if (_isOpen) {
      return;
    }
    _isOpen = true;
    notifyListeners();
  }

  /// Requests the attached popover to close.
  void close() {
    if (!_isOpen) {
      return;
    }
    _isOpen = false;
    notifyListeners();
  }

  /// Toggles the attached popover between open and closed states.
  void toggle() {
    _isOpen = !_isOpen;
    notifyListeners();
  }
}
