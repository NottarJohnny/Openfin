/// Public barrel exporting Openfin's Jellyfin Movies feature module,
/// localization delegate, Riverpod state/providers, and root page.
///
/// External packages must import only
/// `package:feature_movies/feature_movies.dart` and never import
/// `package:feature_movies/src/...` directly.
library;

export 'src/l10n/generated/feature_movies_localizations.dart';
export 'src/module/movies_module_manifest.dart';
export 'src/presentation/pages/movies_module_page.dart';
export 'src/presentation/providers/jellyfin_movies_service_provider.dart';
export 'src/presentation/providers/movies_feature_flags_provider.dart';
export 'src/presentation/providers/movies_feed_view_state.dart';
export 'src/presentation/providers/movies_jellyfin_session_provider.dart';
export 'src/presentation/providers/movies_jellyfin_session_state.dart';
export 'src/presentation/providers/movies_notifier.dart';
export 'src/presentation/providers/movies_slot_entries_provider.dart';
export 'src/presentation/providers/movies_view_state.dart';
