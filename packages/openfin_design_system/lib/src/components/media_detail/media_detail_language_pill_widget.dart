import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import 'language_code_flag_resolver.dart';
import 'media_detail_language_pill_data.dart';

/// Compact zero-blur Glass pill displaying a language track's flag emoji and
/// uppercase ISO language code, plus a dedicated closed-caption icon whenever
/// [data.isSubtitle] is `true`.
///
/// Reused across both the Audio Languages row and the strictly separate
/// Subtitle Languages row inside Media Detail views.
final class MediaDetailLanguagePillWidget extends StatelessWidget {
  /// Creates a [MediaDetailLanguagePillWidget].
  const MediaDetailLanguagePillWidget({required this.data, super.key});

  /// Pure-UI language pill descriptor.
  final MediaDetailLanguagePillData data;

  @override
  Widget build(BuildContext context) {
    final String displayCode = LanguageCodeFlagResolver.resolveDisplayCode(
      data.languageCode,
    );
    if (displayCode.isEmpty) {
      return const SizedBox.shrink();
    }

    final String? flagEmoji = LanguageCodeFlagResolver.resolveFlagEmoji(
      data.languageCode,
    );
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final OpenfinGlassThemeExtension glassTheme = context.openfinGlassTheme;
    final bool isReducedTransparencyActive =
        context.isReducedTransparencyActive;

    final Color fillColor = glassTheme.subtleSurface.resolveFillColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );
    final Color borderColor = glassTheme.subtleSurface.resolveBorderColor(
      isReducedTransparencyActive: isReducedTransparencyActive,
    );

    final String formattedLabel = flagEmoji != null
        ? '$flagEmoji $displayCode'
        : displayCode;

    return Semantics(
      label: data.semanticsLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fillColor,
          borderRadius: OpenfinRadius.extraSmall,
          border: Border.all(color: borderColor),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OpenfinSpacing.extraSmall,
            vertical: OpenfinSpacing.extraExtraSmall,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (data.isSubtitle) ...<Widget>[
                Icon(
                  Icons.closed_caption_outlined,
                  size: OpenfinSpacing.compactIconSize,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: OpenfinSpacing.extraExtraSmall),
              ],
              Text(
                formattedLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.labelMedium?.copyWith(
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
