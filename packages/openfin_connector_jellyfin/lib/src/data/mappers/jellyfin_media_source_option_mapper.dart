import 'package:openfin_core/openfin_core.dart';

import '../dtos/jellyfin_media_source_dto.dart';
import '../dtos/jellyfin_media_stream_dto.dart';
import 'jellyfin_media_stream_parser.dart';
import 'jellyfin_source_video_metadata.dart';

/// Maps raw [JellyfinMediaSourceDto] entries into immutable domain
/// [JellyfinMediaSourceOption] models and extracts normalized primary video
/// metadata via [JellyfinMediaStreamParser].
abstract final class JellyfinMediaSourceOptionMapper {
  static const String _videoStreamType = 'video';

  /// Converts [sourceDtos] into an unmodifiable list of
  /// [JellyfinMediaSourceOption] entities.
  static List<JellyfinMediaSourceOption> toDomainList(
    Iterable<JellyfinMediaSourceDto> sourceDtos,
  ) {
    return List<JellyfinMediaSourceOption>.unmodifiable(
      sourceDtos.map(toDomain),
    );
  }

  /// Converts a single [JellyfinMediaSourceDto] into a
  /// [JellyfinMediaSourceOption].
  static JellyfinMediaSourceOption toDomain(JellyfinMediaSourceDto sourceDto) {
    final JellyfinSourceVideoMetadata videoMetadata = extractVideoMetadata(
      sourceDto.mediaStreams,
    );
    return JellyfinMediaSourceOption(
      id: sourceDto.id,
      name: sourceDto.name,
      container: sourceDto.container,
      bitrate: sourceDto.bitrate,
      sizeBytes: sourceDto.sizeBytes,
      runTimeTicks: sourceDto.runTimeTicks,
      videoWidth: videoMetadata.videoWidth,
      videoHeight: videoMetadata.videoHeight,
      resolutionLabel: videoMetadata.resolutionLabel,
      dynamicRangeLabel: videoMetadata.dynamicRangeLabel,
      videoCodecLabel: videoMetadata.videoCodecLabel,
    );
  }

  /// Extracts primary video dimensions and normalized resolution, dynamic
  /// range, and codec labels from raw Jellyfin `MediaStreams` JSON maps.
  static JellyfinSourceVideoMetadata extractVideoMetadata(
    List<Map<Object?, Object?>> rawMediaStreams,
  ) {
    if (rawMediaStreams.isEmpty) {
      return JellyfinSourceVideoMetadata.empty;
    }

    final List<JellyfinMediaStreamDto> parsedStreams =
        <JellyfinMediaStreamDto>[];
    JellyfinMediaStreamDto? primaryVideoStream;

    for (final Map<Object?, Object?> rawStream in rawMediaStreams) {
      final JellyfinMediaStreamDto? streamDto =
          JellyfinMediaStreamDto.tryFromJson(rawStream);
      if (streamDto == null) {
        continue;
      }
      parsedStreams.add(streamDto);
      if (streamDto.type.trim().toLowerCase() == _videoStreamType) {
        if (primaryVideoStream == null ||
            (!primaryVideoStream.isDefault && streamDto.isDefault)) {
          primaryVideoStream = streamDto;
        }
      }
    }

    if (primaryVideoStream == null) {
      return JellyfinSourceVideoMetadata.empty;
    }

    final JellyfinMediaStreamSummary summary = JellyfinMediaStreamParser.parse(
      parsedStreams,
    );
    final JellyfinVideoQualityInfo? videoQuality = summary.videoQuality;

    return JellyfinSourceVideoMetadata(
      videoWidth: primaryVideoStream.width,
      videoHeight: primaryVideoStream.height,
      resolutionLabel: videoQuality?.resolutionLabel,
      dynamicRangeLabel: videoQuality?.dynamicRangeLabel,
      videoCodecLabel: videoQuality?.codecLabel,
    );
  }
}
