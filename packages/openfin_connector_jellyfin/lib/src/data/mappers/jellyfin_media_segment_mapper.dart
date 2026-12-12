import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_media_segment_dto.dart';

/// Maps [JellyfinMediaSegmentDto] items into sorted domain
/// [JellyfinMediaSegment] objects.
abstract final class JellyfinMediaSegmentMapper {
  /// Converts [dtos] into a start-time-sorted list of [JellyfinMediaSegment]
  /// domain entities, ignoring invalid segments where `endTicks <= startTicks`.
  static List<JellyfinMediaSegment> toDomainList(
    Iterable<JellyfinMediaSegmentDto> dtos,
  ) {
    final List<JellyfinMediaSegment> mapped = <JellyfinMediaSegment>[
      for (final JellyfinMediaSegmentDto dto in dtos)
        if (dto.endTicks > dto.startTicks)
          JellyfinMediaSegment(
            id: dto.id,
            itemId: dto.itemId,
            type: _parseSegmentType(dto.type),
            startTicks: dto.startTicks,
            endTicks: dto.endTicks,
          ),
    ];
    mapped.sort(
      (first, second) => first.startTicks.compareTo(second.startTicks),
    );
    return mapped;
  }

  static JellyfinMediaSegmentType _parseSegmentType(String rawType) {
    switch (rawType.trim().toLowerCase()) {
      case 'intro':
        return JellyfinMediaSegmentType.intro;
      case 'outro':
        return JellyfinMediaSegmentType.outro;
      case 'recap':
        return JellyfinMediaSegmentType.recap;
      case 'commercial':
        return JellyfinMediaSegmentType.commercial;
      case 'preview':
        return JellyfinMediaSegmentType.preview;
      default:
        return JellyfinMediaSegmentType.unknown;
    }
  }
}
