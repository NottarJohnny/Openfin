/// Public barrel exporting Openfin's `dio`-based Jellyfin API connector and
/// HTTP transport configuration.
///
/// External packages must import only
/// `package:openfin_connector_jellyfin/openfin_connector_jellyfin.dart` and
/// never import `package:openfin_connector_jellyfin/src/...` directly.
library;

export 'src/data/client/jellyfin_pooled_http_client_adapter_factory.dart';
export 'src/data/services/dio_jellyfin_connection_service.dart';
export 'src/data/services/dio_jellyfin_media_detail_service.dart';
export 'src/data/services/dio_jellyfin_movies_service.dart';
export 'src/data/services/dio_jellyfin_playback_service.dart';
export 'src/data/services/dio_jellyfin_recommendation_seed_service.dart';
export 'src/data/services/dio_jellyfin_series_service.dart';
export 'src/domain/jellyfin_http_client_config.dart';
