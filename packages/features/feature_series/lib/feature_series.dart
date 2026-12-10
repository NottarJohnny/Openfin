/// Public barrel exporting Openfin's Jellyfin Series feature module,
/// localization delegate, Riverpod state/providers, and root page.
///
/// External packages must import only
/// `package:feature_series/feature_series.dart` and never import
/// `package:feature_series/src/...` directly.
library;

export 'src/l10n/generated/feature_series_localizations.dart';
export 'src/module/series_module_manifest.dart';
export 'src/presentation/pages/series_module_page.dart';
export 'src/presentation/providers/jellyfin_series_service_provider.dart';
export 'src/presentation/providers/series_feature_flags_provider.dart';
export 'src/presentation/providers/series_feed_view_state.dart';
export 'src/presentation/providers/series_jellyfin_session_provider.dart';
export 'src/presentation/providers/series_jellyfin_session_state.dart';
export 'src/presentation/providers/series_notifier.dart';
export 'src/presentation/providers/series_slot_entries_provider.dart';
export 'src/presentation/providers/series_view_state.dart';
