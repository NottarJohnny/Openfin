import '../../models/credentials/jellyfin_session_credentials.dart';
import '../../models/credentials/seerr_session_credentials.dart';
import '../../requests/credentials/clear_jellyfin_credentials_request.dart';
import '../../requests/credentials/clear_seerr_credentials_request.dart';
import '../../requests/credentials/get_jellyfin_credentials_request.dart';
import '../../requests/credentials/get_seerr_credentials_request.dart';
import '../../requests/credentials/save_jellyfin_credentials_request.dart';
import '../../requests/credentials/save_seerr_credentials_request.dart';
import '../../results/action_result.dart';
import '../../results/object_result.dart';

/// Pure-Dart domain service contract managing isolated, OS-encrypted session
/// credentials for **Jellyfin** and **Seerr** media server integrations.
///
/// ### Security & Isolation Guarantees
/// - **Passwordless**: Never accepts or persists raw user passwords.
/// - **Integration Isolation**: Reading, saving, or clearing Jellyfin
///   credentials never affects Seerr credentials (and vice versa).
/// - **Cleartext Isolation**: Never reads from or falls back to cleartext
///   `LocalKeyValueStore`, even when the host OS keyring is locked.
abstract interface class ServerCredentialsVaultService {
  /// Reads persisted [JellyfinSessionCredentials], returning `data: null` with
  /// `ResultStatus.success` when Jellyfin has not been configured yet.
  ///
  /// Returns a failed [ObjectResult] carrying
  /// `OpenfinErrorCodes.secureCredentialsCorrupted` when stored JSON is
  /// malformed, or `OpenfinErrorCodes.secureStorageReadFailed` when the host
  /// keyring is locked or unreadable.
  Future<ObjectResult<JellyfinSessionCredentials?>> getJellyfinCredentials(
    GetJellyfinCredentialsRequest request,
  );

  /// Atomically validates, normalizes, and persists Jellyfin session
  /// credentials described by [request].
  ///
  /// Rejects invalid URLs (`OpenfinErrorCodes.invalidServerUrl`) and blank
  /// identity/token fields (`OpenfinErrorCodes.invalidServerCredentials`) with
  /// `ResultStatus.validationError` before writing to `SecureKeyValueStore`.
  Future<ObjectResult<JellyfinSessionCredentials>> saveJellyfinCredentials(
    SaveJellyfinCredentialsRequest request,
  );

  /// Deletes persisted Jellyfin session credentials while leaving Seerr
  /// credentials untouched.
  Future<ActionResult> clearJellyfinCredentials(
    ClearJellyfinCredentialsRequest request,
  );

  /// Reads persisted [SeerrSessionCredentials], returning `data: null` with
  /// `ResultStatus.success` when Seerr has not been configured yet.
  ///
  /// Returns a failed [ObjectResult] carrying
  /// `OpenfinErrorCodes.secureCredentialsCorrupted` when stored JSON is
  /// malformed, or `OpenfinErrorCodes.secureStorageReadFailed` when the host
  /// keyring is locked or unreadable.
  Future<ObjectResult<SeerrSessionCredentials?>> getSeerrCredentials(
    GetSeerrCredentialsRequest request,
  );

  /// Atomically validates, normalizes, and persists Seerr session credentials
  /// described by [request].
  ///
  /// Rejects invalid URLs (`OpenfinErrorCodes.invalidServerUrl`) and blank
  /// identity/credential fields (`OpenfinErrorCodes.invalidServerCredentials`)
  /// with `ResultStatus.validationError` before writing to
  /// `SecureKeyValueStore`.
  Future<ObjectResult<SeerrSessionCredentials>> saveSeerrCredentials(
    SaveSeerrCredentialsRequest request,
  );

  /// Deletes persisted Seerr session credentials while leaving Jellyfin
  /// credentials untouched.
  Future<ActionResult> clearSeerrCredentials(
    ClearSeerrCredentialsRequest request,
  );
}
