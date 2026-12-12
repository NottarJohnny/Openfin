import 'package:meta/meta.dart';

/// Raw JSON DTO representing a single entry in Seerr's `relatedVideos[]` array
/// returned by `GET api/v1/movie/{id}` or `GET api/v1/tv/{id}`.
@immutable
final class SeerrRelatedVideoDto {
  /// Creates a [SeerrRelatedVideoDto].
  const SeerrRelatedVideoDto({
    this.url,
    this.key,
    this.name,
    this.type,
    this.site,
    this.official = false,
    this.languageCode,
  });

  /// Attempts to parse [rawJson] into a [SeerrRelatedVideoDto], returning
  /// `null` when [rawJson] is not a JSON object.
  static SeerrRelatedVideoDto? tryFromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      return null;
    }
    return SeerrRelatedVideoDto(
      url: _readOptionalString(rawJson['url']),
      key: _readOptionalString(rawJson['key']),
      name: _readOptionalString(rawJson['name']),
      type: _readOptionalString(rawJson['type']),
      site: _readOptionalString(rawJson['site']),
      official: rawJson['official'] == true,
      languageCode:
          _readOptionalString(rawJson['iso_639_1']) ??
          _readOptionalString(rawJson['language']),
    );
  }

  /// Optional full video watch URL (for example
  /// `https://www.youtube.com/watch?v=<key>`).
  final String? url;

  /// Optional provider video key (for example an 11-character YouTube video
  /// ID).
  final String? key;

  /// Optional human-readable video title.
  final String? name;

  /// Optional video classification (`Trailer`, `Teaser`, `Clip`, `Featurette`,
  /// `Behind the Scenes`, `Bloopers`).
  final String? type;

  /// Optional hosting provider name (`YouTube`, `Vimeo`, etc.).
  final String? site;

  /// Whether TMDB/Seerr marks this video as official.
  final bool official;

  /// Optional ISO 639-1 language code (`iso_639_1`).
  final String? languageCode;

  static String? _readOptionalString(Object? rawValue) {
    if (rawValue is String && rawValue.trim().isNotEmpty) {
      return rawValue.trim();
    }
    return null;
  }
}
