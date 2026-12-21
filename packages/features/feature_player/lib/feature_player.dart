/// Public barrel exporting Openfin's fullscreen Video Player feature module,
/// Riverpod session providers, domain resolvers, and EN/FR localizations.
///
/// External packages must import only
/// `package:feature_player/feature_player.dart` and never import
/// `package:feature_player/src/...` directly.
library;

export 'src/domain/player_active_segment_resolver.dart';
export 'src/domain/player_cast_artwork_url_builder.dart';
export 'src/domain/player_cast_load_request_builder.dart';
export 'src/domain/player_feature_flags_state.dart';
export 'src/domain/player_jellyfin_session_state.dart';
export 'src/domain/player_launch_backdrop_url_builder.dart';
export 'src/domain/player_quality_preset.dart';
export 'src/domain/player_quality_preset_catalog.dart';
export 'src/domain/player_session_error_kind.dart';
export 'src/domain/player_session_switch_snapshot.dart';
export 'src/domain/player_track_continuity_resolver.dart';
export 'src/domain/player_transient_notice_kind.dart';
export 'src/domain/player_video_surface_builder.dart';
export 'src/domain/player_vpn_cast_relay_notice_mapper.dart';
export 'src/domain/player_vpn_cast_relay_url_rewriter.dart';
export 'src/domain/trailer_player_error_kind.dart';
export 'src/l10n/generated/feature_player_localizations.dart';
export 'src/l10n/player_time_formatter.dart';
export 'src/l10n/player_title_formatter.dart';
export 'src/module/player_module_manifest.dart';
export 'src/presentation/mappers/player_hud_contract_mapper.dart';
export 'src/presentation/pages/player_page.dart';
export 'src/presentation/pages/trailer_player_page.dart';
export 'src/presentation/providers/external_url_launcher_service_provider.dart';
export 'src/presentation/providers/jellyfin_playback_service_provider.dart';
export 'src/presentation/providers/player_active_hud_variant_provider.dart';
export 'src/presentation/providers/player_cast_service_provider.dart';
export 'src/presentation/providers/player_device_control_service_provider.dart';
export 'src/presentation/providers/player_engine_factory_provider.dart';
export 'src/presentation/providers/player_feature_flags_provider.dart';
export 'src/presentation/providers/player_jellyfin_session_provider.dart';
export 'src/presentation/providers/player_session_notifier.dart';
export 'src/presentation/providers/player_subtitle_preferences_provider.dart';
export 'src/presentation/providers/player_video_surface_builder_provider.dart';
export 'src/presentation/providers/trailer_capability_enabled_provider.dart';
export 'src/presentation/providers/trailer_player_engine_factory_provider.dart';
export 'src/presentation/providers/trailer_player_session_notifier.dart';
export 'src/presentation/providers/trailer_stream_resolver_service_provider.dart';
export 'src/presentation/providers/vpn_cast_foreground_keeper_service_provider.dart';
export 'src/presentation/providers/vpn_cast_relay_service_provider.dart';
export 'src/presentation/state/player_session_view_state.dart';
export 'src/presentation/state/trailer_player_view_state.dart';
export 'src/presentation/widgets/trailer_player_error_recovery_widget.dart';
