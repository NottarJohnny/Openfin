import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Reusable selectable Glass option tile representing a single UI component
/// variant inside `ComponentSlotFamilyCardWidget`.
///
/// Renders zero `BackdropFilter` layers, enforces a `>= 48dp` interactive touch
/// target, highlights the active selection with a crisp `selectedBorderWidth`
/// rim, and exposes semantic selection state for accessibility.
final class ComponentVariantOptionTileWidget extends StatelessWidget {
  /// Creates a [ComponentVariantOptionTileWidget].
  const ComponentVariantOptionTileWidget({
    required this.variantId,
    required this.title,
    required this.description,
    required this.aspectRatioLabel,
    required this.isSelected,
    required this.isDefault,
    required this.activeBadgeLabel,
    required this.defaultBadgeLabel,
    this.onSelected,
    super.key,
  });

  /// Machine-readable variant identifier used for stable widget keys.
  final String variantId;

  /// Localized display title of the variant.
  final String title;

  /// Localized explanatory description of the variant's layout style.
  final String description;

  /// Localized aspect-ratio / layout pill label (e.g., `2:3 Poster`).
  final String aspectRatioLabel;

  /// Whether this variant is currently the active resolved variant for its
  /// slot.
  final bool isSelected;

  /// Whether this variant is the slot's canonical default fallback.
  final bool isDefault;

  /// Localized label for the Active badge shown when [isSelected] is `true`.
  final String activeBadgeLabel;

  /// Localized label for the Default badge shown when [isDefault] is `true`.
  final String defaultBadgeLabel;

  /// Callback invoked when the user taps this variant option.
  final VoidCallback? onSelected;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Semantics(
      button: true,
      selected: isSelected,
      label: '$title, $aspectRatioLabel',
      child: GlassSurfaceWidget(
        level: GlassSurfaceLevel.subtle,
        enableBlur: false,
        borderRadius: OpenfinRadius.medium,
        tintColor: isSelected ? colorScheme.primary : null,
        borderColorOverride: isSelected ? colorScheme.primary : null,
        borderWidthOverride: isSelected
            ? OpenfinSpacing.selectedBorderWidth
            : OpenfinSpacing.glassBorderWidth,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: ValueKey<String>('component_variant_option_$variantId'),
            borderRadius: OpenfinRadius.medium,
            onTap: onSelected,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: OpenfinSpacing.minimumTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.all(OpenfinSpacing.small),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Padding(
                      padding: const EdgeInsets.only(
                        top: OpenfinSpacing.extraExtraSmall,
                      ),
                      child: Icon(
                        isSelected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_unchecked_rounded,
                        size: OpenfinSpacing.standardIconSize,
                        color: isSelected
                            ? colorScheme.primary
                            : colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: OpenfinSpacing.small),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Wrap(
                            spacing: OpenfinSpacing.extraSmall,
                            runSpacing: OpenfinSpacing.extraExtraSmall,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: <Widget>[
                              Text(
                                title,
                                style: textTheme.titleSmall?.copyWith(
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              GlassStatusBadgeWidget(
                                label: aspectRatioLabel,
                                tone: isSelected
                                    ? GlassStatusTone.primary
                                    : GlassStatusTone.neutral,
                              ),
                              if (isSelected)
                                GlassStatusBadgeWidget(
                                  label: activeBadgeLabel,
                                  tone: GlassStatusTone.positive,
                                ),
                              if (isDefault)
                                GlassStatusBadgeWidget(
                                  label: defaultBadgeLabel,
                                ),
                            ],
                          ),
                          const SizedBox(
                            height: OpenfinSpacing.extraExtraSmall,
                          ),
                          Text(
                            description,
                            style: textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
