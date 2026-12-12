/// Public barrel exporting Openfin's `media_kit` (`libmpv`) playback engine
/// adapter and Flutter video surface widget.
///
/// External packages must import only
/// `package:openfin_player/openfin_player.dart` and never import
/// `package:openfin_player/src/...` directly.
library;

export 'src/data/media_kit_player_engine.dart';
export 'src/data/media_kit_player_engine_factory.dart';
export 'src/data/media_kit_track_mapper.dart';
export 'src/data/openfin_player_bootstrap.dart';
export 'src/presentation/media_kit_subtitle_configuration_mapper.dart';
export 'src/presentation/media_kit_video_fit_mapper.dart';
export 'src/presentation/media_kit_video_surface_widget.dart';
