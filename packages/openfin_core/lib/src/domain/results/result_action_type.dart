/// Standardized operation verbs carried by every [BaseRequest] and [BaseResult]
/// to classify the intent of a domain operation.
enum ResultActionType {
  /// Reads or queries data without mutating persistent or in-memory state.
  fetch,

  /// Creates a new entity or resource.
  create,

  /// Modifies or resets an existing entity, setting, or resource.
  update,

  /// Removes an existing entity or resource.
  delete,

  /// Establishes, refreshes, or revokes an authentication session.
  authenticate,

  /// Executes a side-effecting command that does not fit CRUD semantics.
  command,
}
