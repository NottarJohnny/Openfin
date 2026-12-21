import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../focus/glass_focus_frame_widget.dart';
import '../surfaces/glass_surface_widget.dart';
import 'media_detail_version_option_data.dart';
import 'media_detail_version_picker_dialog_widget.dart';
import 'media_detail_version_selector_data.dart';

/// Zero-blur reusable Glass selector trigger allowing users to choose a
/// physical media version before launching playback.
///
/// Supports a full-width standard presentation (used on Movie Media Detail
/// views) and a compact pill presentation (`isCompact: true`, used inside
/// scrolling Episode cards). Always keeps `enableBlur: false` to preserve
/// Openfin's `<= 2` `BackdropFilter` budget inside scrolling views.
final class MediaDetailVersionSelectorWidget extends StatelessWidget {
  /// Creates a [MediaDetailVersionSelectorWidget].
  const MediaDetailVersionSelectorWidget({
    required this.selector,
    this.isCompact = false,
    super.key,
  });

  /// Compact trigger minimum height (`36dp`) for inline episode card chips.
  static const double _compactMinHeight = 36.0;

  /// Pure-UI version selector contract providing options, labels, and callback.
  final MediaDetailVersionSelectorData selector;

  /// When `true`, renders a compact inline chip suited to episode cards.
  final bool isCompact;

  @override
  Widget build(BuildContext context) {
    final MediaDetailVersionOptionData? selectedOption =
        selector.selectedOption;
    if (selectedOption == null) {
      return const SizedBox.shrink();
    }

    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;
    final String? subtitle = selectedOption.subtitle;

    return Tooltip(
      message: selector.tooltip,
      child: Semantics(
        button: true,
        label: '${selector.label}: ${selectedOption.label}',
        child: GlassFocusFrameWidget(
          borderRadius: isCompact ? OpenfinRadius.pill : OpenfinRadius.medium,
          child: GlassSurfaceWidget(
            level: GlassSurfaceLevel.subtle,
            enableBlur: false,
            borderRadius: isCompact ? OpenfinRadius.pill : OpenfinRadius.medium,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: isCompact
                    ? OpenfinRadius.pill
                    : OpenfinRadius.medium,
                onTap: () => _openVersionPicker(context),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight: isCompact
                        ? _compactMinHeight
                        : OpenfinSpacing.minimumTouchTarget,
                  ),
                  child: Padding(
                    padding: isCompact
                        ? const EdgeInsets.symmetric(
                            horizontal: OpenfinSpacing.small,
                            vertical: OpenfinSpacing.extraExtraSmall,
                          )
                        : const EdgeInsets.symmetric(
                            horizontal: OpenfinSpacing.medium,
                            vertical: OpenfinSpacing.small,
                          ),
                    child: Row(
                      mainAxisSize: isCompact
                          ? MainAxisSize.min
                          : MainAxisSize.max,
                      children: <Widget>[
                        Icon(
                          Icons.layers_outlined,
                          size: isCompact
                              ? OpenfinSpacing.compactIconSize
                              : OpenfinSpacing.standardIconSize,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(width: OpenfinSpacing.extraSmall),
                        Flexible(
                          child: isCompact
                              ? Text(
                                  selectedOption.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: textTheme.labelMedium?.copyWith(
                                    color: colorScheme.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: <Widget>[
                                    Text(
                                      '${selector.label} · '
                                      '${selectedOption.label}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: textTheme.titleSmall?.copyWith(
                                        color: colorScheme.onSurface,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    if (subtitle != null &&
                                        subtitle.isNotEmpty) ...<Widget>[
                                      const SizedBox(
                                        height: OpenfinSpacing.extraExtraSmall,
                                      ),
                                      Text(
                                        subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: textTheme.labelSmall?.copyWith(
                                          color: colorScheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                        const SizedBox(width: OpenfinSpacing.extraSmall),
                        Icon(
                          Icons.expand_more_rounded,
                          size: isCompact
                              ? OpenfinSpacing.compactIconSize
                              : OpenfinSpacing.standardIconSize,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openVersionPicker(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return MediaDetailVersionPickerDialogWidget(selector: selector);
      },
    );
  }
}
