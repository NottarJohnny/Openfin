import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/player_feature_flags_state.dart';

/// Overridable Riverpod provider bridging live runtime values of the three
/// player feature flags into `feature_player`.
final Provider<PlayerFeatureFlagsState> playerFeatureFlagsProvider =
    Provider<PlayerFeatureFlagsState>(
      (Ref ref) => PlayerFeatureFlagsState.defaults,
    );
