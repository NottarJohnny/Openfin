import 'package:flutter/widgets.dart';
import 'package:openfin_core/openfin_core.dart';

/// Maps Openfin's pure-Dart [PlayerVideoFitMode] to Flutter's [BoxFit]
/// consumed by `media_kit_video`'s `Video` widget.
abstract final class MediaKitVideoFitMapper {
  /// Converts [fitMode] to the corresponding [BoxFit] scaling mode.
  static BoxFit toBoxFit(PlayerVideoFitMode fitMode) {
    switch (fitMode) {
      case PlayerVideoFitMode.contain:
        return BoxFit.contain;
      case PlayerVideoFitMode.cover:
        return BoxFit.cover;
      case PlayerVideoFitMode.stretch:
        return BoxFit.fill;
    }
  }
}
