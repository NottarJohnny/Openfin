/// Public barrel exporting Openfin's core-required Settings feature module,
/// reactive Riverpod providers/notifiers, localization delegate, and Level-2
/// Settings sections.
///
/// External packages must import only
/// `package:feature_settings/feature_settings.dart` and never import
/// `package:feature_settings/src/...` directly.
library;

export 'src/data/companion/companion_onboarding_server_service_factory.dart';
export 'src/domain/models/jellyfin_quick_connect_code_formatter.dart';
export 'src/domain/models/staged_server_endpoints.dart';
export 'src/domain/models/wireguard_byte_count_formatter.dart';
export 'src/l10n/generated/feature_settings_localizations.dart';
export 'src/l10n/settings_error_message_resolver.dart';
export 'src/module/settings_module_manifest.dart';
export 'src/presentation/pages/settings_module_page.dart';
export 'src/presentation/providers/bootstrap/bootstrap_greeting_provider.dart';
export 'src/presentation/providers/bootstrap/bootstrap_greeting_service_provider.dart';
export 'src/presentation/providers/bootstrap/startup_preferences_snapshot_provider.dart';
export 'src/presentation/providers/components/available_component_variants_provider.dart';
export 'src/presentation/providers/components/component_registry_provider.dart';
export 'src/presentation/providers/components/component_variant_preferences_notifier.dart';
export 'src/presentation/providers/components/component_variant_preferences_service_provider.dart';
export 'src/presentation/providers/components/resolved_component_variant_provider.dart';
export 'src/presentation/providers/feature_flags/feature_flag_definitions_provider.dart';
export 'src/presentation/providers/feature_flags/feature_flag_service_provider.dart';
export 'src/presentation/providers/feature_flags/feature_flags_notifier.dart';
export 'src/presentation/providers/feature_flags/openfin_app_platform_provider.dart';
export 'src/presentation/providers/feature_flags/settings_slot_entries_provider.dart';
export 'src/presentation/providers/integrations/jellyfin_connection_notifier.dart';
export 'src/presentation/providers/integrations/jellyfin_connection_service_provider.dart';
export 'src/presentation/providers/integrations/jellyfin_device_id_service_provider.dart';
export 'src/presentation/providers/integrations/network_connectivity_observer_provider.dart';
export 'src/presentation/providers/integrations/network_transport_notifier.dart';
export 'src/presentation/providers/integrations/network_transport_preferences_service_provider.dart';
export 'src/presentation/providers/integrations/seerr_connection_notifier.dart';
export 'src/presentation/providers/integrations/seerr_connection_service_provider.dart';
export 'src/presentation/providers/integrations/wireguard_profile_import_service_provider.dart';
export 'src/presentation/providers/integrations/wireguard_profile_vault_service_provider.dart';
export 'src/presentation/providers/integrations/wireguard_tunnel_service_provider.dart';
export 'src/presentation/providers/onboarding/companion_onboarding_notifier.dart';
export 'src/presentation/providers/onboarding/companion_onboarding_server_service_provider.dart';
export 'src/presentation/providers/onboarding/jellyfin_quick_connect_notifier.dart';
export 'src/presentation/providers/preferences/language_preference_notifier.dart';
export 'src/presentation/providers/preferences/language_preference_service_provider.dart';
export 'src/presentation/providers/preferences/media_detail_preferences_notifier.dart';
export 'src/presentation/providers/preferences/media_detail_preferences_service_provider.dart';
export 'src/presentation/providers/preferences/subtitle_preferences_notifier.dart';
export 'src/presentation/providers/preferences/subtitle_preferences_service_provider.dart';
export 'src/presentation/providers/preferences/theme_preferences_notifier.dart';
export 'src/presentation/providers/preferences/theme_preferences_service_provider.dart';
export 'src/presentation/providers/storage/local_key_value_store_provider.dart';
export 'src/presentation/providers/storage/secure_key_value_store_provider.dart';
export 'src/presentation/providers/storage/server_credentials_vault_service_provider.dart';
export 'src/presentation/state/companion_onboarding_phase.dart';
export 'src/presentation/state/companion_onboarding_view_state.dart';
export 'src/presentation/state/component_variant_preferences_view_state.dart';
export 'src/presentation/state/feature_flags_view_state.dart';
export 'src/presentation/state/jellyfin_connection_view_state.dart';
export 'src/presentation/state/jellyfin_quick_connect_phase.dart';
export 'src/presentation/state/jellyfin_quick_connect_view_state.dart';
export 'src/presentation/state/language_preference_view_state.dart';
export 'src/presentation/state/media_detail_preferences_view_state.dart';
export 'src/presentation/state/network_transport_view_state.dart';
export 'src/presentation/state/seerr_connection_view_state.dart';
export 'src/presentation/state/subtitle_preferences_view_state.dart';
export 'src/presentation/state/theme_preferences_view_state.dart';
export 'src/presentation/state/wireguard_status_badge_descriptor.dart';
export 'src/presentation/widgets/appearance/glass_surface_gallery_section_widget.dart';
export 'src/presentation/widgets/components/component_variants_section_widget.dart';
export 'src/presentation/widgets/components/media_carousel_variant_widget_factory.dart';
export 'src/presentation/widgets/diagnostics/runtime_diagnostics_section_widget.dart';
export 'src/presentation/widgets/integrations/jellyfin_integration_section_widget.dart';
export 'src/presentation/widgets/integrations/network/network_transport_integration_section_widget.dart';
export 'src/presentation/widgets/integrations/seerr_integration_section_widget.dart';
export 'src/presentation/widgets/onboarding/companion_onboarding_banner_card_widget.dart';
export 'src/presentation/widgets/onboarding/companion_onboarding_dialog_widget.dart';
export 'src/presentation/widgets/onboarding/jellyfin_quick_connect_dialog_widget.dart';
