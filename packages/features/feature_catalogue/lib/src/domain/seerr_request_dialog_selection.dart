import 'package:meta/meta.dart';

/// Immutable user selection returned when confirming
/// `SeerrRequestMediaDialogWidget`.
@immutable
final class SeerrRequestDialogSelection {
  /// Creates an immutable [SeerrRequestDialogSelection].
  SeerrRequestDialogSelection({
    required this.is4k,
    this.serverId,
    this.profileId,
    this.rootFolder,
    Iterable<int>? seasons,
  }) : seasons = seasons != null ? List<int>.unmodifiable(seasons) : null;

  /// Whether the user requested the 4K tier (`true`) or Standard (`false`).
  final bool is4k;

  /// Optional selected Radarr/Sonarr server identifier (`null` on default
  /// fallback).
  final int? serverId;

  /// Optional selected Radarr/Sonarr quality profile identifier (`null` on
  /// default fallback).
  final int? profileId;

  /// Optional selected root folder path (`null` on default fallback).
  final String? rootFolder;

  /// Optional selected TV season numbers (`null` for movies).
  final List<int>? seasons;
}
