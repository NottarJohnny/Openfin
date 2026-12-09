import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';

/// Standardized Glass section header displaying a prominent [title], optional
/// supporting [subtitle], and optional [trailing] badge or action widget.
///
/// Uses a responsive [Wrap] when [trailing] is provided so long localized
/// titles, narrow split Master panes, and elevated accessibility text scales
/// wrap cleanly onto a second line instead of causing horizontal overflow.
final class GlassSectionHeaderWidget extends StatelessWidget {
  /// Creates a [GlassSectionHeaderWidget].
  const GlassSectionHeaderWidget({
    required this.title,
    this.subtitle,
    this.trailing,
    super.key,
  });

  /// Primary localized section heading.
  final String title;

  /// Optional supporting caption below [title].
  final String? subtitle;

  /// Optional trailing control or badge aligned to the right when space allows.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final Widget headingColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          title,
          style: textTheme.titleLarge?.copyWith(color: colorScheme.onSurface),
        ),
        if (subtitle != null) ...<Widget>[
          const SizedBox(height: OpenfinSpacing.extraExtraSmall),
          Text(
            subtitle!,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );

    if (trailing == null) {
      return headingColumn;
    }

    return SizedBox(
      width: double.infinity,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: OpenfinSpacing.small,
        runSpacing: OpenfinSpacing.extraSmall,
        children: <Widget>[headingColumn, trailing!],
      ),
    );
  }
}
