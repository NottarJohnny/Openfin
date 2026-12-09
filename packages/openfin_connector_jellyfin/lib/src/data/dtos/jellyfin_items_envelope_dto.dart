import 'package:meta/meta.dart';

/// Raw JSON DTO parsing Jellyfin's standard list envelope
/// (`{ "Items": [...], "TotalRecordCount": N, "StartIndex": M }`).
@immutable
final class JellyfinItemsEnvelopeDto {
  /// Creates a [JellyfinItemsEnvelopeDto].
  JellyfinItemsEnvelopeDto({
    required List<Object?> items,
    required this.totalRecordCount,
    required this.startIndex,
  }) : items = List<Object?>.unmodifiable(items);

  /// Parses and validates a decoded Jellyfin items envelope JSON object.
  ///
  /// Throws a [FormatException] when [rawJson] is not a JSON object or when
  /// `Items` is present with a non-list value.
  factory JellyfinItemsEnvelopeDto.fromJson(Object? rawJson) {
    if (rawJson is! Map<Object?, Object?>) {
      throw const FormatException(
        'Jellyfin items envelope response was not a JSON object.',
      );
    }

    final Object? rawItems = rawJson['Items'];
    final List<Object?> parsedItems;
    if (rawItems == null) {
      parsedItems = const <Object?>[];
    } else if (rawItems is List<Object?>) {
      parsedItems = rawItems;
    } else {
      throw const FormatException(
        'Jellyfin items envelope contained a non-list "Items" field.',
      );
    }

    final Object? rawTotalCount = rawJson['TotalRecordCount'];
    final int totalRecordCount = rawTotalCount is num
        ? rawTotalCount.toInt()
        : parsedItems.length;

    final Object? rawStartIndex = rawJson['StartIndex'];
    final int startIndex = rawStartIndex is num ? rawStartIndex.toInt() : 0;

    return JellyfinItemsEnvelopeDto(
      items: parsedItems,
      totalRecordCount: totalRecordCount < 0 ? 0 : totalRecordCount,
      startIndex: startIndex < 0 ? 0 : startIndex,
    );
  }

  /// Raw JSON item entries returned inside `Items`.
  final List<Object?> items;

  /// Total number of matching records reported by Jellyfin.
  final int totalRecordCount;

  /// Zero-based start offset echoed by Jellyfin.
  final int startIndex;
}
