import 'jellyfin_media_source_formatted_label.dart';
import 'jellyfin_media_source_option.dart';
import 'jellyfin_playback_source.dart';

/// Pure-Dart formatter that builds consistent human-readable version titles
/// and concise technical metadata summaries for Jellyfin `MediaSource` entries.
///
/// Guarantees that missing metadata fields are omitted gracefully without
/// rendering `"null"`, empty separators, or raw opaque source identifiers.
abstract final class JellyfinMediaSourceLabelFormatter {
  static const String _metadataSeparator = ' · ';
  static const int _bitsPerMegabit = 1000000;
  static const int _bitsPerKilobit = 1000;
  static const int _bytesPerGigabyte = 1073741824;
  static const int _bytesPerMegabyte = 1048576;
  static const int _bytesPerKilobyte = 1024;

  /// Formats a pre-launch [JellyfinMediaSourceOption] into a
  /// [JellyfinMediaSourceFormattedLabel].
  ///
  /// Uses [fallbackTitle] (for example a localized `Version 1`) whenever
  /// [option.name] is blank or identical to [option.id].
  static JellyfinMediaSourceFormattedLabel formatOption(
    JellyfinMediaSourceOption option, {
    required String fallbackTitle,
  }) {
    return format(
      id: option.id,
      name: option.name,
      fallbackTitle: fallbackTitle,
      resolutionLabel: option.resolutionLabel,
      dynamicRangeLabel: option.dynamicRangeLabel,
      videoCodecLabel: option.videoCodecLabel,
      container: option.container,
      bitrate: option.bitrate,
      sizeBytes: option.sizeBytes,
    );
  }

  /// Formats a negotiated [JellyfinPlaybackSource] into a
  /// [JellyfinMediaSourceFormattedLabel].
  ///
  /// Uses [fallbackTitle] whenever [source.name] is blank or identical to
  /// [source.mediaSourceId].
  static JellyfinMediaSourceFormattedLabel formatPlaybackSource(
    JellyfinPlaybackSource source, {
    required String fallbackTitle,
  }) {
    return format(
      id: source.mediaSourceId,
      name: source.name,
      fallbackTitle: fallbackTitle,
      resolutionLabel: source.resolutionLabel,
      dynamicRangeLabel: source.dynamicRangeLabel,
      videoCodecLabel: source.videoCodecLabel,
      container: source.container,
      bitrate: source.bitrate,
      sizeBytes: source.sizeBytes,
    );
  }

  /// Formats raw media source metadata into a
  /// [JellyfinMediaSourceFormattedLabel].
  static JellyfinMediaSourceFormattedLabel format({
    required String id,
    required String name,
    required String fallbackTitle,
    String? resolutionLabel,
    String? dynamicRangeLabel,
    String? videoCodecLabel,
    String? container,
    int? bitrate,
    int? sizeBytes,
  }) {
    final String normalizedTitle = _resolveTitle(
      id: id,
      name: name,
      fallbackTitle: fallbackTitle,
    );
    final List<String> metadataSegments = <String>[];

    _addTrimmedSegment(metadataSegments, resolutionLabel);
    _addTrimmedSegment(metadataSegments, dynamicRangeLabel);
    _addTrimmedSegment(metadataSegments, videoCodecLabel);

    final String? normalizedContainer = container?.trim();
    if (normalizedContainer != null && normalizedContainer.isNotEmpty) {
      metadataSegments.add(normalizedContainer.toUpperCase());
    }

    final String? formattedBitrate = _formatBitrate(bitrate);
    if (formattedBitrate != null) {
      metadataSegments.add(formattedBitrate);
    }

    final String? formattedSize = _formatSizeBytes(sizeBytes);
    if (formattedSize != null) {
      metadataSegments.add(formattedSize);
    }

    return JellyfinMediaSourceFormattedLabel(
      title: normalizedTitle,
      subtitle: metadataSegments.isEmpty
          ? null
          : metadataSegments.join(_metadataSeparator),
    );
  }

  static String _resolveTitle({
    required String id,
    required String name,
    required String fallbackTitle,
  }) {
    final String trimmedName = name.trim();
    final String trimmedId = id.trim();
    if (trimmedName.isEmpty ||
        (trimmedId.isNotEmpty &&
            trimmedName.toLowerCase() == trimmedId.toLowerCase())) {
      return fallbackTitle;
    }
    return trimmedName;
  }

  static void _addTrimmedSegment(List<String> target, String? rawSegment) {
    final String? trimmed = rawSegment?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      target.add(trimmed);
    }
  }

  static String? _formatBitrate(int? bitrateBps) {
    if (bitrateBps == null || bitrateBps <= 0) {
      return null;
    }
    if (bitrateBps >= _bitsPerMegabit) {
      final double megabitsPerSecond = bitrateBps / _bitsPerMegabit;
      return '${_formatCompactDecimal(megabitsPerSecond)} Mbps';
    }
    final int kilobitsPerSecond = (bitrateBps / _bitsPerKilobit).round();
    if (kilobitsPerSecond <= 0) {
      return null;
    }
    return '$kilobitsPerSecond Kbps';
  }

  static String? _formatSizeBytes(int? sizeBytes) {
    if (sizeBytes == null || sizeBytes <= 0) {
      return null;
    }
    if (sizeBytes >= _bytesPerGigabyte) {
      final double gigabytes = sizeBytes / _bytesPerGigabyte;
      return '${_formatCompactDecimal(gigabytes)} GB';
    }
    if (sizeBytes >= _bytesPerMegabyte) {
      final int megabytes = (sizeBytes / _bytesPerMegabyte).round();
      return '$megabytes MB';
    }
    final int kilobytes = (sizeBytes / _bytesPerKilobyte).round();
    if (kilobytes <= 0) {
      return null;
    }
    return '$kilobytes KB';
  }

  static String _formatCompactDecimal(double value) {
    final String oneDecimal = value.toStringAsFixed(1);
    if (oneDecimal.endsWith('.0')) {
      return oneDecimal.substring(0, oneDecimal.length - 2);
    }
    return oneDecimal;
  }
}
