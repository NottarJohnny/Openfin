/// Public barrel exporting Openfin's Seerr Catalogue feature module,
/// localization delegate, domain contracts, Riverpod state/providers, and
/// root page.
///
/// External packages must import only
/// `package:feature_catalogue/feature_catalogue.dart` and never import
/// `package:feature_catalogue/src/...` directly.
library;

export 'src/domain/catalogue_default_season_resolver.dart';
export 'src/domain/catalogue_detail_target.dart';
export 'src/domain/catalogue_feature_flags_state.dart';
export 'src/domain/catalogue_filter_validation_result.dart';
export 'src/domain/catalogue_filter_validator.dart';
export 'src/domain/catalogue_for_you_rail_id.dart';
export 'src/domain/catalogue_recommendation_seed_source.dart';
export 'src/domain/catalogue_tab.dart';
export 'src/domain/seerr_request_dialog_selection.dart';
export 'src/l10n/generated/feature_catalogue_localizations.dart';
export 'src/module/catalogue_module_manifest.dart';
export 'src/presentation/pages/catalogue_module_page.dart';
export 'src/presentation/providers/catalogue_active_carousel_variant_provider.dart';
export 'src/presentation/providers/catalogue_active_detail_variant_provider.dart';
export 'src/presentation/providers/catalogue_ambient_trailer_dependencies_provider.dart';
export 'src/presentation/providers/catalogue_feature_flags_provider.dart';
export 'src/presentation/providers/catalogue_feed_view_state.dart';
export 'src/presentation/providers/catalogue_jellyfin_cross_link_resolver_provider.dart';
export 'src/presentation/providers/catalogue_jellyfin_seed_resolver_provider.dart';
export 'src/presentation/providers/catalogue_media_detail_notifier.dart';
export 'src/presentation/providers/catalogue_media_detail_preferences_provider.dart';
export 'src/presentation/providers/catalogue_media_detail_view_state.dart';
export 'src/presentation/providers/catalogue_notifier.dart';
export 'src/presentation/providers/catalogue_open_on_jellyfin_callback_provider.dart';
export 'src/presentation/providers/catalogue_open_trailer_callback_provider.dart';
export 'src/presentation/providers/catalogue_reset_carousel_variant_callback_provider.dart';
export 'src/presentation/providers/catalogue_reset_detail_variant_callback_provider.dart';
export 'src/presentation/providers/catalogue_seerr_session_provider.dart';
export 'src/presentation/providers/catalogue_seerr_session_state.dart';
export 'src/presentation/providers/catalogue_slot_entries_provider.dart';
export 'src/presentation/providers/catalogue_view_state.dart';
export 'src/presentation/providers/for_you/catalogue_for_you_rail_notifier.dart';
export 'src/presentation/providers/for_you/catalogue_for_you_rail_state.dart';
export 'src/presentation/providers/seerr_catalogue_service_provider.dart';
export 'src/presentation/providers/seerr_media_detail_service_provider.dart';
export 'src/presentation/widgets/detail/catalogue_media_detail_container_widget.dart';
