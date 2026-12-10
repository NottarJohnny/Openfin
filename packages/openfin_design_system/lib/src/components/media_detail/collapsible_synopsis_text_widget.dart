import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';

/// Reusable collapsible text widget that clamps [text] to [collapsedMaxLines]
/// and reveals a localized [seeMoreLabel] / [seeLessLabel] toggle whenever the
/// text actually overflows the collapsed line budget.
///
/// Reused for both the main Media Detail synopsis (`4–5` lines) and every
/// scrolling Episode card description (`2–3` lines).
final class CollapsibleSynopsisTextWidget extends StatefulWidget {
  /// Creates a [CollapsibleSynopsisTextWidget].
  const CollapsibleSynopsisTextWidget({
    required this.text,
    required this.seeMoreLabel,
    required this.seeLessLabel,
    this.collapsedMaxLines = 4,
    this.textStyle,
    super.key,
  });

  /// Full plot synopsis or episode description text.
  final String text;

  /// Localized label shown when collapsed and overflowing.
  final String seeMoreLabel;

  /// Localized label shown when expanded.
  final String seeLessLabel;

  /// Maximum lines displayed before truncation when collapsed.
  final int collapsedMaxLines;

  /// Optional override text style; defaults to `textTheme.bodyMedium`.
  final TextStyle? textStyle;

  @override
  State<CollapsibleSynopsisTextWidget> createState() =>
      _CollapsibleSynopsisTextWidgetState();
}

final class _CollapsibleSynopsisTextWidgetState
    extends State<CollapsibleSynopsisTextWidget> {
  bool _isExpanded = false;

  @override
  void didUpdateWidget(covariant CollapsibleSynopsisTextWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _isExpanded = false;
    }
  }

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  @override
  Widget build(BuildContext context) {
    final String trimmedText = widget.text.trim();
    if (trimmedText.isEmpty) {
      return const SizedBox.shrink();
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final TextStyle effectiveStyle =
        (widget.textStyle ?? textTheme.bodyMedium ?? const TextStyle())
            .copyWith(color: colorScheme.onSurfaceVariant);

    return LayoutBuilder(
      builder: (BuildContext layoutContext, BoxConstraints constraints) {
        // Measure whether the text actually exceeds [collapsedMaxLines] at the
        // current layout width so short synopses never display a redundant
        // "See more" toggle.
        final TextPainter overflowPainter = TextPainter(
          text: TextSpan(text: trimmedText, style: effectiveStyle),
          maxLines: widget.collapsedMaxLines,
          textDirection: Directionality.of(layoutContext),
          textScaler: MediaQuery.textScalerOf(layoutContext),
        )..layout(maxWidth: constraints.maxWidth);

        final bool didOverflow = overflowPainter.didExceedMaxLines;
        overflowPainter.dispose();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              trimmedText,
              maxLines: _isExpanded ? null : widget.collapsedMaxLines,
              overflow: _isExpanded
                  ? TextOverflow.visible
                  : TextOverflow.ellipsis,
              style: effectiveStyle,
            ),
            if (didOverflow) ...<Widget>[
              const SizedBox(height: OpenfinSpacing.extraExtraSmall),
              Semantics(
                button: true,
                label: _isExpanded ? widget.seeLessLabel : widget.seeMoreLabel,
                child: InkWell(
                  onTap: _toggleExpanded,
                  borderRadius: BorderRadius.circular(
                    OpenfinSpacing.extraSmall,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: OpenfinSpacing.extraExtraSmall,
                    ),
                    child: Text(
                      _isExpanded ? widget.seeLessLabel : widget.seeMoreLabel,
                      style: textTheme.labelMedium?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
