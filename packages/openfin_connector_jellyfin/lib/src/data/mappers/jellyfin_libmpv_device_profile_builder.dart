/// Builds a Jellyfin `DeviceProfile` JSON payload tailored for Openfin's
/// `media_kit` (`libmpv`) playback backend.
///
/// ### WHY This Profile Is Broadly Permissive for Direct Play
/// `libmpv` bundles full FFmpeg demuxers and decoders (including MKV/MP4/WebM/TS
/// containers, H.264/HEVC/AV1/VP9 video, AAC/AC3/EAC3/DTS/TrueHD/Opus/FLAC
/// audio, and native `SRT`/`ASS`/`SSA`/`VTT`/`PGS`/`VOBSUB` subtitles).
/// Advertising these capabilities allows Jellyfin to prefer zero-transcode
/// **Direct Play** whenever bandwidth allows, while still providing a clean
/// **HLS** transcoding fallback profile when [forceTranscoding] is `true` or
/// when the server enforces a `maxStreamingBitrate` cap.
abstract final class JellyfinLibmpvDeviceProfileBuilder {
  /// Default high bitrate ceiling (`120 Mbps`) used when no explicit
  /// `maxStreamingBitrate` cap is requested.
  static const int defaultMaxStreamingBitrate = 120000000;

  /// Builds the `DeviceProfile` map passed inside `POST Items/{itemId}/PlaybackInfo`.
  static Map<String, Object?> build({
    int? maxStreamingBitrate,
    bool forceTranscoding = false,
  }) {
    final int effectiveMaxBitrate =
        maxStreamingBitrate ?? defaultMaxStreamingBitrate;

    return <String, Object?>{
      'Name': 'Openfin libmpv',
      'MaxStreamingBitrate': effectiveMaxBitrate,
      'MaxStaticBitrate': effectiveMaxBitrate,
      'MusicStreamingTranscodingBitrate': 384000,
      // When `forceTranscoding` is requested (for example after a Direct Play
      // initialization failure), omit DirectPlayProfiles so Jellyfin returns
      // a guaranteed HLS transcoding URL immediately.
      'DirectPlayProfiles': forceTranscoding
          ? const <Map<String, Object?>>[]
          : const <Map<String, Object?>>[
              <String, Object?>{
                'Container':
                    'mkv,mp4,m4v,mov,webm,ts,mpegts,avi,flv,ogg,ogv,m2ts',
                'Type': 'Video',
                'VideoCodec':
                    'h264,hevc,h265,av1,vp9,vp8,mpeg4,mpeg2video,vc1,mjpeg',
                'AudioCodec':
                    'aac,ac3,eac3,dts,dca,truehd,opus,flac,mp3,vorbis,pcm,'
                    'pcm_s16le,pcm_s24le,alac,mp2',
              },
            ],
      'TranscodingProfiles': const <Map<String, Object?>>[
        <String, Object?>{
          'Container': 'ts',
          'Type': 'Video',
          'VideoCodec': 'h264,hevc',
          'AudioCodec': 'aac,ac3,eac3,mp3,opus',
          'Protocol': 'hls',
          'Context': 'Streaming',
          'MaxAudioChannels': '6',
          'MinSegments': 2,
          'BreakOnNonKeyFrames': true,
          'EnableSubtitlesInManifest': true,
        },
      ],
      // List `Embed` before `External` so Jellyfin keeps embedded container
      // subtitles inside Direct Play streams while still serving sidecar files
      // over `External` delivery URLs.
      'SubtitleProfiles': const <Map<String, Object?>>[
        <String, Object?>{'Format': 'srt', 'Method': 'Embed'},
        <String, Object?>{'Format': 'subrip', 'Method': 'Embed'},
        <String, Object?>{'Format': 'vtt', 'Method': 'Embed'},
        <String, Object?>{'Format': 'webvtt', 'Method': 'Embed'},
        <String, Object?>{'Format': 'ass', 'Method': 'Embed'},
        <String, Object?>{'Format': 'ssa', 'Method': 'Embed'},
        <String, Object?>{'Format': 'pgssub', 'Method': 'Embed'},
        <String, Object?>{'Format': 'pgs', 'Method': 'Embed'},
        <String, Object?>{'Format': 'dvdsub', 'Method': 'Embed'},
        <String, Object?>{'Format': 'dvbsub', 'Method': 'Embed'},
        <String, Object?>{'Format': 'mov_text', 'Method': 'Embed'},
        <String, Object?>{'Format': 'srt', 'Method': 'External'},
        <String, Object?>{'Format': 'subrip', 'Method': 'External'},
        <String, Object?>{'Format': 'vtt', 'Method': 'External'},
        <String, Object?>{'Format': 'webvtt', 'Method': 'External'},
        <String, Object?>{'Format': 'ass', 'Method': 'External'},
        <String, Object?>{'Format': 'ssa', 'Method': 'External'},
      ],
    };
  }
}
