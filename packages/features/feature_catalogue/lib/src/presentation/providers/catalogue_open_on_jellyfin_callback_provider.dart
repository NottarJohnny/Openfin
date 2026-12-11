import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Overridable navigation callback invoked when the user taps **Open on
/// Jellyfin** inside a Seerr Catalogue Detail view, bridged by the app shell
/// composition root to deep-link into `/library`.
final Provider<ValueChanged<JellyfinCrossLinkMatch>?>
catalogueOpenOnJellyfinCallbackProvider =
    Provider<ValueChanged<JellyfinCrossLinkMatch>?>((Ref ref) {
      return null;
    });
