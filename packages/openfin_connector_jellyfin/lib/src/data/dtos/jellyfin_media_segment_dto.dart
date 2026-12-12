/// Raw DTO parsing a single entry from Jellyfin's `GET MediaSegments/{itemId}`
/// JSON payload (`Items` array).
final class JellyfinMediaSegmentDto {
  /// Creates a [JellyfinMediaSegmentDto].
  const JellyfinMediaSegmentDto({
    required this.id,
    required this.itemId,
    required this.type,
    required this.startTicks,
    required this.endTicks,
  });

  /// Parses a [JellyfinMediaSegmentDto] from decoded JSON [rawJson].
  ///
  /// Throws a [FormatException] when required fields are missing or malformed.
  factory JellyfinMediaSegmentDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Jellyfin MediaSegment entry must be a JSON object.',
      );
    }

    final Object? rawId = rawJson['Id'];
    final Object? rawItemId = rawJson['ItemId'];
    final Object? rawType = rawJson['Type'];
    final int? parsedStartTicks = _parseInt(rawJson['StartTicks']);
    final int? parsedEndTicks = _parseInt(rawJson['EndTicks']);

    if (rawType is! String ||
        rawType.trim().isEmpty ||
        parsedStartTicks == null ||
        parsedEndTicks == null) {
      throw const FormatException(
        'Jellyfin MediaSegment entry is missing Type, StartTicks, or EndTicks.',
      );
    }

    return JellyfinMediaSegmentDto(
      id: rawId is String && rawId.trim().isNotEmpty
          ? rawId.trim()
          : '${rawType.trim()}_$parsedStartTicks',
      itemId: rawItemId is String ? rawItemId.trim() : '',
      type: rawType.trim(),
      startTicks: parsedStartTicks,
      endTicks: parsedEndTicks,
    );
  }

  /// Segment identifier (`Id`).
  final String id;

  /// Owning media item identifier (`ItemId`).
  final String itemId;

  /// Raw Jellyfin segment type string (`Intro`, `Outro`, `Recap`, etc.).
  final String type;

  /// Segment start timestamp in Jellyfin ticks.
  final int startTicks;

  /// Segment end timestamp in Jellyfin ticks.
  final int endTicks;

  static int? _parseInt(Object? rawValue) {
    if (rawValue is int) {
      return rawValue;
    }
    if (rawValue is num) {
      return rawValue.toInt();
    }
    return null;
  }
}
