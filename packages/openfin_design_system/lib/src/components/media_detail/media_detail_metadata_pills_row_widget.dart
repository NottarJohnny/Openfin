import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import '../feedback/glass_status_badge_widget.dart';
import 'media_detail_language_pill_data.dart';
import 'media_detail_language_pill_widget.dart';
import 'media_detail_pill_data.dart';

/// Reusable wrapped row of metadata pills or language pills used across the
/// primary metadata, genre, technical quality, audio language, and subtitle
/// language sections of Openfin's unified Media Detail view.
///
/// Collapses cleanly to [SizedBox.shrink] when both [pills] and
/// [languagePills] are empty so disabled pill families never leave blank gaps.
final class MediaDetailMetadataPillsRowWidget extends StatelessWidget {
  /// Creates a [MediaDetailMetadataPillsRowWidget].
  const MediaDetailMetadataPillsRowWidget({
    this.pills = const <MediaDetailPillData>[],
    this.languagePills = const <MediaDetailLanguagePillData>[],
    this.leadingIcon,
    this.semanticsLabel,
    super.key,
  });

  /// Standard semantic/neutral metadata pills.
  final List<MediaDetailPillData> pills;

  /// Language pills rendered with flag + ISO code (and subtitle icon when
  /// `isSubtitle` is `true`).
  final List<MediaDetailLanguagePillData> languagePills;

  /// Optional subtle leading icon introducing the pill group (for example
  /// an audio speaker or closed-caption icon).
  final IconData? leadingIcon;

  /// Optional screen-reader container label describing the pill group.
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    if (pills.isEmpty && languagePills.isEmpty) {
      return const SizedBox.shrink();
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final Widget pillWrap = Wrap(
      spacing: OpenfinSpacing.extraSmall,
      runSpacing: OpenfinSpacing.extraSmall,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (leadingIcon != null)
          Icon(
            leadingIcon,
            size: OpenfinSpacing.compactIconSize,
            color: colorScheme.onSurfaceVariant,
          ),
        for (final MediaDetailPillData pill in pills)
          GlassStatusBadgeWidget(
            label: pill.label,
            tone: pill.tone,
            icon: pill.icon,
          ),
        for (final MediaDetailLanguagePillData languagePill in languagePills)
          MediaDetailLanguagePillWidget(data: languagePill),
      ],
    );

    if (semanticsLabel != null && semanticsLabel!.trim().isNotEmpty) {
      return Semantics(container: true, label: semanticsLabel, child: pillWrap);
    }
    return pillWrap;
  }
}
