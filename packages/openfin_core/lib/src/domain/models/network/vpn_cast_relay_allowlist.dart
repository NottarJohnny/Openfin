import 'package:meta/meta.dart';

/// Immutable active-media allowlist enforced by the embedded Go LAN Cast relay
/// (`ADR-0015`).
///
/// Restricts LAN Cast receiver access exclusively to the active playback item's
/// exact resource paths (Direct Play video stream, active `.m3u8` playlist,
/// external WebVTT subtitles, and active media artwork) and tightly scoped HLS
/// directory prefixes (`>= 2` non-empty path segments). General Jellyfin APIs
/// and Seerr endpoints are never admitted.
@immutable
final class VpnCastRelayAllowlist {
  /// Creates an immutable [VpnCastRelayAllowlist] with unmodifiable path lists.
  VpnCastRelayAllowlist({
    Iterable<String> exactPaths = const <String>[],
    Iterable<String> hlsDirectoryPrefixes = const <String>[],
  }) : exactPaths = List<String>.unmodifiable(exactPaths),
       hlsDirectoryPrefixes = List<String>.unmodifiable(hlsDirectoryPrefixes);

  /// Empty sentinel allowlist admitting zero upstream paths.
  static final VpnCastRelayAllowlist empty = VpnCastRelayAllowlist();

  /// Exact upstream URL pathnames authorized for the active Cast media item
  /// (for example `/Videos/<itemId>/stream.mp4`, `/Videos/<itemId>/Subtitles/...`,
  /// and `/Items/<itemId>/Images/Backdrop`).
  final List<String> exactPaths;

  /// Scoped upstream directory prefixes (ending with `/`, at least 2 non-empty
  /// path segments) authorized for active HLS media segments, variant
  /// playlists, keys, and subtitles.
  final List<String> hlsDirectoryPrefixes;

  /// Returns `true` when neither [exactPaths] nor [hlsDirectoryPrefixes]
  /// contains any authorized entry.
  bool get isEmpty => exactPaths.isEmpty && hlsDirectoryPrefixes.isEmpty;

  /// Returns `true` when at least one exact path or HLS directory prefix is
  /// registered.
  bool get isNotEmpty => !isEmpty;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    if (other is! VpnCastRelayAllowlist ||
        other.exactPaths.length != exactPaths.length ||
        other.hlsDirectoryPrefixes.length != hlsDirectoryPrefixes.length) {
      return false;
    }
    for (int index = 0; index < exactPaths.length; index++) {
      if (other.exactPaths[index] != exactPaths[index]) {
        return false;
      }
    }
    for (int index = 0; index < hlsDirectoryPrefixes.length; index++) {
      if (other.hlsDirectoryPrefixes[index] != hlsDirectoryPrefixes[index]) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll(exactPaths),
    Object.hashAll(hlsDirectoryPrefixes),
  );

  @override
  String toString() {
    return 'VpnCastRelayAllowlist('
        'exactPaths: $exactPaths, '
        'hlsDirectoryPrefixes: $hlsDirectoryPrefixes'
        ')';
  }
}
