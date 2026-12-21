import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_section_header_widget.dart';
import 'media_detail_cast_card_widget.dart';
import 'media_detail_cast_member_data.dart';

/// Reusable, zero-blur horizontal Cast rail displaying a localized section
/// heading and uniform-height [MediaDetailCastCardWidget] tiles.
///
/// Collapses to `SizedBox.shrink()` when [castMembers] is empty. Dynamically
/// scales the horizontal rail height from `MediaQuery.textScalerOf(context)` so
/// 2-line actor names and 2-line character roles remain fully legible without
/// `RenderFlex` overflow at elevated OS accessibility text scales.
final class MediaDetailCastRailWidget extends StatelessWidget {
  /// Creates a [MediaDetailCastRailWidget].
  const MediaDetailCastRailWidget({
    required this.sectionTitle,
    required this.castMembers,
    super.key,
  });

  /// Uniform logical width of each cast card (`108dp`), pairing a crisp
  /// `108x162` `2:3` headshot with 2-line name and role typography.
  static const double _cardWidth = 108.0;

  /// Portrait height matching `_cardWidth` at the canonical `2:3` ratio.
  static const double _portraitHeight = _cardWidth * 1.5;

  /// Default font size fallback for actor names when `labelMedium` omits one.
  static const double _defaultNameFontSize = 12.0;

  /// Default line height multiplier fallback for actor names.
  static const double _defaultNameLineHeight = 1.25;

  /// Default font size fallback for character roles when `bodySmall` omits one.
  static const double _defaultRoleFontSize = 12.0;

  /// Default line height multiplier fallback for character roles.
  static const double _defaultRoleLineHeight = 1.4;

  /// Maximum text lines allocated for both actor name and character role.
  static const int _maxTextLines = 2;

  /// Vertical safety margin absorbing font descender / subpixel rounding
  /// across platform text renderers.
  static const double _footerSafetyBuffer = 8.0;

  /// Localized section heading (for example `Cast` / `Distribution`).
  final String sectionTitle;

  /// Ordered cast cards displayed inside the horizontal rail.
  final List<MediaDetailCastMemberData> castMembers;

  @override
  Widget build(BuildContext context) {
    if (castMembers.isEmpty) {
      return const SizedBox.shrink();
    }

    final TextTheme textTheme = Theme.of(context).textTheme;
    final TextScaler textScaler = MediaQuery.textScalerOf(context);

    // WHY: Horizontal `ListView` requires a bounded cross-axis height.
    // Computing the uniform card height from the `2:3` portrait height plus
    // text-scaler-adjusted 2-line name + 2-line role heights prevents
    // `RenderFlex` overflow under large OS accessibility font scales while
    // keeping every card optically aligned even when some cast lack roles.
    final double nameFontSize =
        textTheme.labelMedium?.fontSize ?? _defaultNameFontSize;
    final double nameLineHeight =
        textTheme.labelMedium?.height ?? _defaultNameLineHeight;
    final double roleFontSize =
        textTheme.bodySmall?.fontSize ?? _defaultRoleFontSize;
    final double roleLineHeight =
        textTheme.bodySmall?.height ?? _defaultRoleLineHeight;

    final double scaledNameHeight =
        textScaler.scale(nameFontSize) * nameLineHeight * _maxTextLines;
    final double scaledRoleHeight =
        textScaler.scale(roleFontSize) * roleLineHeight * _maxTextLines;
    const double footerVerticalPadding = OpenfinSpacing.extraSmall * 2;
    const double borderOverhead = OpenfinSpacing.glassBorderWidth * 2;
    final double railHeight =
        (_portraitHeight +
                footerVerticalPadding +
                OpenfinSpacing.extraExtraSmall +
                scaledNameHeight +
                scaledRoleHeight +
                borderOverhead +
                _footerSafetyBuffer)
            .ceilToDouble();

    final String trimmedTitle = sectionTitle.trim();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (trimmedTitle.isNotEmpty) ...<Widget>[
          GlassSectionHeaderWidget(title: trimmedTitle),
          const SizedBox(height: OpenfinSpacing.small),
        ],
        SizedBox(
          height: railHeight,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: castMembers.length,
            separatorBuilder: (BuildContext separatorContext, int index) {
              return const SizedBox(width: OpenfinSpacing.small);
            },
            itemBuilder: (BuildContext itemContext, int index) {
              final MediaDetailCastMemberData member = castMembers[index];
              return MediaDetailCastCardWidget(
                key: ValueKey<String>(member.memberKey),
                member: member,
                width: _cardWidth,
              );
            },
          ),
        ),
      ],
    );
  }
}
