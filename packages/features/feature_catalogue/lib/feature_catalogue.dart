/// Public barrel exporting Openfin's Seerr Catalogue feature module,
/// localization delegate, domain contracts, Riverpod state/providers, and
/// root page.
///
/// External packages must import only
/// `package:feature_catalogue/feature_catalogue.dart` and never import
/// `package:feature_catalogue/src/...` directly.
library;

export 'src/domain/catalogue_filter_validation_result.dart';
export 'src/domain/catalogue_filter_validator.dart';
export 'src/domain/catalogue_tab.dart';
export 'src/l10n/generated/feature_catalogue_localizations.dart';
export 'src/module/catalogue_module_manifest.dart';
export 'src/presentation/pages/catalogue_module_page.dart';
export 'src/presentation/providers/catalogue_feature_flags_provider.dart';
export 'src/presentation/providers/catalogue_feed_view_state.dart';
export 'src/presentation/providers/catalogue_notifier.dart';
export 'src/presentation/providers/catalogue_seerr_session_provider.dart';
export 'src/presentation/providers/catalogue_seerr_session_state.dart';
export 'src/presentation/providers/catalogue_slot_entries_provider.dart';
export 'src/presentation/providers/catalogue_view_state.dart';
export 'src/presentation/providers/seerr_catalogue_service_provider.dart';
