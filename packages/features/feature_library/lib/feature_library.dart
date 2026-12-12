/// Public barrel exporting Openfin's unified Jellyfin Library feature module,
/// localization delegate, typed detail selection contract, Riverpod
/// state/providers, and root page.
///
/// External packages must import only
/// `package:feature_library/feature_library.dart` and never import
/// `package:feature_library/src/...` directly.
library;

export 'src/domain/library_default_season_resolver.dart';
export 'src/domain/library_detail_target.dart';
export 'src/domain/library_selected_item.dart';
export 'src/domain/library_tab.dart';
export 'src/l10n/generated/feature_library_localizations.dart';
export 'src/module/library_module_manifest.dart';
export 'src/presentation/pages/library_module_page.dart';
export 'src/presentation/providers/jellyfin_library_movies_service_provider.dart';
export 'src/presentation/providers/jellyfin_library_series_service_provider.dart';
export 'src/presentation/providers/jellyfin_media_detail_service_provider.dart';
export 'src/presentation/providers/library_active_detail_variant_provider.dart';
export 'src/presentation/providers/library_ambient_trailer_dependencies_provider.dart';
export 'src/presentation/providers/library_feature_flags_provider.dart';
export 'src/presentation/providers/library_feed_view_state.dart';
export 'src/presentation/providers/library_jellyfin_session_provider.dart';
export 'src/presentation/providers/library_jellyfin_session_state.dart';
export 'src/presentation/providers/library_media_detail_notifier.dart';
export 'src/presentation/providers/library_media_detail_preferences_provider.dart';
export 'src/presentation/providers/library_media_detail_view_state.dart';
export 'src/presentation/providers/library_movies_tab_state.dart';
export 'src/presentation/providers/library_notifier.dart';
export 'src/presentation/providers/library_open_trailer_callback_provider.dart';
export 'src/presentation/providers/library_playback_callback_provider.dart';
export 'src/presentation/providers/library_reset_detail_variant_callback_provider.dart';
export 'src/presentation/providers/library_series_tab_state.dart';
export 'src/presentation/providers/library_slot_entries_provider.dart';
export 'src/presentation/providers/library_view_state.dart';
export 'src/presentation/widgets/detail/library_media_detail_container_widget.dart';
