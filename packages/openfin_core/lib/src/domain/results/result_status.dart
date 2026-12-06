/// Standardized outcome statuses returned by every [BaseResult] subclass across
/// Openfin services, repositories, and use cases.
enum ResultStatus {
  /// The operation completed fully without error.
  success,

  /// The operation failed due to an unexpected or unclassified error.
  failure,

  /// The operation succeeded partially (for example, some items were resolved
  /// while non-critical enrichment failed).
  partialSuccess,

  /// The caller is unauthenticated or lacks permission for the requested action.
  unauthorized,

  /// The requested resource does not exist on the target source or server.
  notFound,

  /// The operation could not reach a required remote server because the device
  /// or server is offline.
  offline,

  /// The operation was explicitly cancelled before completion.
  cancelled,

  /// One or more input fields on the request failed domain validation.
  validationError,
}
