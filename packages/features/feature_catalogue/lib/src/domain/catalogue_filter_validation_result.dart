import 'package:meta/meta.dart';
import 'package:openfin_core/openfin_core.dart';

/// Immutable validation result produced by `CatalogueFilterValidator` when
/// parsing and verifying draft Glass Filter Popup inputs.
@immutable
final class CatalogueFilterValidationResult {
  /// Creates a [CatalogueFilterValidationResult].
  const CatalogueFilterValidationResult({
    this.criteria,
    this.releaseYearErrorKey,
    this.ratingErrorKey,
    this.minVoteCountErrorKey,
    this.runtimeErrorKey,
  });

  /// Validated [SeerrCatalogueFilterCriteria], or `null` when any field failed
  /// validation.
  final SeerrCatalogueFilterCriteria? criteria;

  /// Optional localization error key for the release year range fields.
  final String? releaseYearErrorKey;

  /// Optional localization error key for the TMDB rating range fields.
  final String? ratingErrorKey;

  /// Optional localization error key for the minimum vote count field.
  final String? minVoteCountErrorKey;

  /// Optional localization error key for the runtime range fields.
  final String? runtimeErrorKey;

  /// Returns `true` when every field passed validation and [criteria] is
  /// available.
  bool get isValid =>
      criteria != null &&
      releaseYearErrorKey == null &&
      ratingErrorKey == null &&
      minVoteCountErrorKey == null &&
      runtimeErrorKey == null;
}
