/// Public barrel exporting Openfin's unified Jellyfin Library feature module,
/// localization delegate, typed detail selection contract, Riverpod
/// state/providers, and root page.
///
/// External packages must import only
/// `package:feature_library/feature_library.dart` and never import
/// `package:feature_library/src/...` directly.
library;

export 'src/domain/library_selected_item.dart';
export 'src/domain/library_tab.dart';
export 'src/l10n/generated/feature_library_localizations.dart';
export 'src/module/library_module_manifest.dart';
export 'src/presentation/pages/library_module_page.dart';
export 'src/presentation/providers/jellyfin_library_movies_service_provider.dart';
export 'src/presentation/providers/jellyfin_library_series_service_provider.dart';
export 'src/presentation/providers/library_feature_flags_provider.dart';
export 'src/presentation/providers/library_feed_view_state.dart';
export 'src/presentation/providers/library_jellyfin_session_provider.dart';
export 'src/presentation/providers/library_jellyfin_session_state.dart';
export 'src/presentation/providers/library_movies_tab_state.dart';
export 'src/presentation/providers/library_notifier.dart';
export 'src/presentation/providers/library_series_tab_state.dart';
export 'src/presentation/providers/library_slot_entries_provider.dart';
export 'src/presentation/providers/library_view_state.dart';
