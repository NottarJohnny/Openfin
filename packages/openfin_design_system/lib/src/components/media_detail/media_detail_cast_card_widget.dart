import 'package:material_ui/material_ui.dart';

import '../../theme/openfin_glass_theme_extension.dart';
import '../../theme/openfin_theme_context_extension.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import 'media_detail_cast_member_data.dart';
import 'media_detail_cast_portrait_widget.dart';

/// Reusable, read-only, zero-blur Liquid Glass cast card rendered inside
/// `MediaDetailCastRailWidget`.
///
/// Displays a `2:3` [MediaDetailCastPortraitWidget], the actor's display name
/// (max 2 lines with ellipsis), and the optional character role (max 2 lines
/// with ellipsis, completely omitted when absent). Tapping the card is a
/// strict no-op in #59.
final class MediaDetailCastCardWidget extends StatelessWidget {
  /// Creates a [MediaDetailCastCardWidget].
  const MediaDetailCastCardWidget({
    required this.member,
    required this.width,
    super.key,
  });

  /// Maximum lines permitted for the actor's display name.
  static const int _maxTextLines = 2;

  /// Pure-UI cast member descriptor.
  final MediaDetailCastMemberData member;

  /// Fixed logical width of this card inside the horizontal Cast rail.
  final double width;

  @override
  Widget build(BuildContext context) {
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

    final String? trimmedRole = member.role?.trim();
    final bool hasRole = trimmedRole != null && trimmedRole.isNotEmpty;

    return Semantics(
      container: true,
      label: member.semanticsLabel,
      child: ExcludeSemantics(
        child: SizedBox(
          width: width,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: OpenfinRadius.medium,
              border: Border.all(color: borderColor),
            ),
            child: ClipRRect(
              borderRadius: OpenfinRadius.medium,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  MediaDetailCastPortraitWidget(
                    name: member.name,
                    profileImageUrl: member.profileImageUrl,
                    borderRadius: BorderRadius.zero,
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(OpenfinSpacing.extraSmall),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            member.name,
                            maxLines: _maxTextLines,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.labelMedium?.copyWith(
                              color: colorScheme.onSurface,
                            ),
                          ),
                          if (hasRole) ...<Widget>[
                            const SizedBox(
                              height: OpenfinSpacing.extraExtraSmall,
                            ),
                            Text(
                              trimmedRole,
                              maxLines: _maxTextLines,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
