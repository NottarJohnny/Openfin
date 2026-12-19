/// Public barrel exporting Openfin's `dio`-based Seerr v1 API connector and
/// HTTP transport configuration.
///
/// External packages must import only
/// `package:openfin_connector_seerr/openfin_connector_seerr.dart` and never
/// import `package:openfin_connector_seerr/src/...` directly.
library;

export 'src/data/client/seerr_pooled_http_client_adapter_factory.dart';
export 'src/data/services/dio_seerr_catalogue_service.dart';
export 'src/data/services/dio_seerr_connection_service.dart';
export 'src/data/services/dio_seerr_media_detail_service.dart';
export 'src/domain/seerr_http_client_config.dart';
