import 'package:openfin_core/openfin_core.dart';
import 'package:test/test.dart';

void main() {
  group('LoadCastMediaRequestTest', () {
    const List<CastSubtitleTrackDescriptor> subtitleTracks =
        <CastSubtitleTrackDescriptor>[
          CastSubtitleTrackDescriptor(
            trackId: 1,
            streamIndex: 3,
            url: 'https://media.example.com/Videos/movie-1/src-1/Subtitles/3/0/Stream.vtt',
            title: 'English',
            languageCode: 'en',
          ),
          CastSubtitleTrackDescriptor(
            trackId: 2,
            streamIndex: 4,
            url: 'https://media.example.com/Videos/movie-1/src-1/Subtitles/4/0/Stream.vtt',
            title: 'French',
            languageCode: 'fr',
          ),
        ];

    // Context: LoadCastMediaRequest is constructed with an HTTPS stream URL, metadata, start position, and external WebVTT subtitle tracks.
    // Expected result: Preserves all fields verbatim and sets BaseRequest.actionType to ResultActionType.command.
    test('constructor_withHttpsStreamAndSubtitles_preservesFields', () {
      const LoadCastMediaRequest request = LoadCastMediaRequest(
        mediaUrl: 'https://media.example.com/videos/movie-1/master.m3u8?api_key=token',
        contentType: 'application/x-mpegURL',
        title: 'Dune',
        subtitle: 'Part One',
        artworkUrl: 'https://media.example.com/Items/movie-1/Images/Backdrop?api_key=token',
        startPosition: Duration(minutes: 15, seconds: 42),
        autoPlay: false,
        subtitleTracks: subtitleTracks,
        activeSubtitleTrackId: 2,
        correlationId: 'corr-cast-1',
        serverId: 'server-jellyfin-1',
      );

      expect(request.actionType, ResultActionType.command);
      expect(
        request.mediaUrl,
        'https://media.example.com/videos/movie-1/master.m3u8?api_key=token',
      );
      expect(request.contentType, 'application/x-mpegURL');
      expect(request.title, 'Dune');
      expect(request.subtitle, 'Part One');
      expect(
        request.artworkUrl,
        'https://media.example.com/Items/movie-1/Images/Backdrop?api_key=token',
      );
      expect(request.startPosition, const Duration(minutes: 15, seconds: 42));
      expect(request.autoPlay, isFalse);
      expect(request.subtitleTracks, subtitleTracks);
      expect(request.activeSubtitleTrackId, 2);
      expect(request.correlationId, 'corr-cast-1');
      expect(request.serverId, 'server-jellyfin-1');
    });

    // Context: Two LoadCastMediaRequest instances are constructed with identical values versus a differing subtitle track list.
    // Expected result: Identical requests compare equal with matching hashCodes, while differing requests compare unequal.
    test('equality_identicalRequests_returnsTrue', () {
      final LoadCastMediaRequest firstRequest = LoadCastMediaRequest(
        mediaUrl: 'https://media.example.com/videos/movie-1/stream.mp4',
        contentType: 'video/mp4',
        title: 'Arrival',
        subtitle: '2016',
        artworkUrl: 'https://media.example.com/Items/movie-1/Images/Primary',
        startPosition: const Duration(seconds: 90),
        subtitleTracks: List<CastSubtitleTrackDescriptor>.of(subtitleTracks),
        activeSubtitleTrackId: 1,
      );
      final LoadCastMediaRequest identicalRequest = LoadCastMediaRequest(
        mediaUrl: 'https://media.example.com/videos/movie-1/stream.mp4',
        contentType: 'video/mp4',
        title: 'Arrival',
        subtitle: '2016',
        artworkUrl: 'https://media.example.com/Items/movie-1/Images/Primary',
        startPosition: const Duration(seconds: 90),
        subtitleTracks: List<CastSubtitleTrackDescriptor>.of(subtitleTracks),
        activeSubtitleTrackId: 1,
      );
      const LoadCastMediaRequest differentRequest = LoadCastMediaRequest(
        mediaUrl: 'https://media.example.com/videos/movie-1/stream.mp4',
        contentType: 'video/mp4',
        title: 'Arrival',
        subtitle: '2016',
        artworkUrl: 'https://media.example.com/Items/movie-1/Images/Primary',
        startPosition: Duration(seconds: 90),
      );

      expect(firstRequest, equals(identicalRequest));
      expect(firstRequest.hashCode, equals(identicalRequest.hashCode));
      expect(firstRequest, isNot(equals(differentRequest)));
    });
  });
}
