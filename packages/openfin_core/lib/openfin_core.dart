/// Public barrel exporting Openfin's pure-Dart core contracts, domain models,
/// and local services.
///
/// External packages must import only `package:openfin_core/openfin_core.dart`
/// and never import `package:openfin_core/src/...` directly.
library;

export 'src/data/services/in_memory_theme_preferences_service.dart';
export 'src/data/services/local_bootstrap_greeting_service.dart';
export 'src/domain/constants/openfin_error_codes.dart';
export 'src/domain/constants/openfin_error_localization_keys.dart';
export 'src/domain/models/bootstrap_greeting.dart';
export 'src/domain/models/openfin_accent_palette.dart';
export 'src/domain/models/openfin_accent_palette_preset.dart';
export 'src/domain/models/openfin_accent_palette_presets.dart';
export 'src/domain/models/openfin_accent_role.dart';
export 'src/domain/models/openfin_color_validator.dart';
export 'src/domain/models/openfin_theme_mode.dart';
export 'src/domain/models/openfin_theme_preferences.dart';
export 'src/domain/requests/base_request.dart';
export 'src/domain/requests/get_bootstrap_greeting_request.dart';
export 'src/domain/requests/get_theme_preferences_request.dart';
export 'src/domain/requests/paginated_request.dart';
export 'src/domain/requests/reset_theme_preferences_request.dart';
export 'src/domain/requests/sort_order.dart';
export 'src/domain/requests/update_reduced_transparency_request.dart';
export 'src/domain/requests/update_theme_preferences_request.dart';
export 'src/domain/results/action_result.dart';
export 'src/domain/results/base_result.dart';
export 'src/domain/results/collection_result.dart';
export 'src/domain/results/object_result.dart';
export 'src/domain/results/openfin_error.dart';
export 'src/domain/results/result_action_type.dart';
export 'src/domain/results/result_status.dart';
export 'src/domain/services/bootstrap_greeting_service.dart';
export 'src/domain/services/theme_preferences_service.dart';
