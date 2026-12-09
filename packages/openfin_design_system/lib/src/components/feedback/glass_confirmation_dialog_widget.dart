import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_button_variant.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../surfaces/glass_surface_widget.dart';

/// Reusable elevated Glass confirmation dialog used for destructive or
/// state-changing user confirmations (such as disconnecting a server).
final class GlassConfirmationDialogWidget extends StatelessWidget {
  /// Creates a [GlassConfirmationDialogWidget].
  const GlassConfirmationDialogWidget({
    required this.title,
    required this.message,
    required this.confirmLabel,
    required this.cancelLabel,
    this.icon,
    super.key,
  });

  /// Maximum horizontal width so the confirmation dialog stays balanced on
  /// tablets and desktop viewports.
  static const double _maxDialogWidth = 420.0;

  /// Localized dialog heading.
  final String title;

  /// Localized confirmation explanation body.
  final String message;

  /// Localized confirmation button label.
  final String confirmLabel;

  /// Localized cancel button label.
  final String cancelLabel;

  /// Optional leading icon rendered beside [title].
  final IconData? icon;

  /// Displays a [GlassConfirmationDialogWidget] modally and resolves to `true`
  /// when the user confirms or `false` when dismissed/cancelled.
  static Future<bool> show({
    required BuildContext context,
    required String title,
    required String message,
    required String confirmLabel,
    required String cancelLabel,
    IconData? icon,
  }) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) {
        return GlassConfirmationDialogWidget(
          title: title,
          message: message,
          confirmLabel: confirmLabel,
          cancelLabel: cancelLabel,
          icon: icon,
        );
      },
    );
    return confirmed ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(OpenfinSpacing.large),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxDialogWidth),
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.elevated,
          borderRadius: OpenfinRadius.extraLarge,
          padding: const EdgeInsets.all(OpenfinSpacing.large),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  if (icon != null) ...<Widget>[
                    Icon(
                      icon,
                      size: OpenfinSpacing.standardIconSize,
                      color: colorScheme.primary,
                    ),
                    const SizedBox(width: OpenfinSpacing.small),
                  ],
                  Expanded(
                    child: Text(
                      title,
                      style: textTheme.titleLarge?.copyWith(
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: OpenfinSpacing.small),
              Text(
                message,
                style: textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: OpenfinSpacing.large),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: <Widget>[
                  GlassActionButtonWidget(
                    label: cancelLabel,
                    variant: GlassButtonVariant.secondary,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(width: OpenfinSpacing.small),
                  GlassActionButtonWidget(
                    label: confirmLabel,
                    onPressed: () => Navigator.of(context).pop(true),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
