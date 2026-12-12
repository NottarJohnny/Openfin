import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../controls/glass_icon_action_button_widget.dart';
import 'media_detail_action_data.dart';
import 'media_detail_secondary_action_data.dart';

/// Contextual Media Detail action bar rendering one prominent labeled primary
/// CTA alongside zero-blur icon-only secondary buttons (with accessibility
/// tooltips) and optional cross-module slot action widgets.
final class MediaDetailActionBarWidget extends StatelessWidget {
  /// Creates a [MediaDetailActionBarWidget].
  const MediaDetailActionBarWidget({
    this.primaryAction,
    this.secondaryLabeledActions = const <MediaDetailActionData>[],
    this.secondaryActions = const <MediaDetailSecondaryActionData>[],
    this.trailingSlotActionWidgets = const <Widget>[],
    super.key,
  });

  /// Optional prominent labeled primary button.
  final MediaDetailActionData? primaryAction;

  /// Optional labeled secondary action buttons (for example **Watch Trailer**).
  final List<MediaDetailActionData> secondaryLabeledActions;

  /// Optional icon-only secondary action buttons (Favorite, Watched, Restart,
  /// Cancel Request, Remove Media / Request Removal).
  final List<MediaDetailSecondaryActionData> secondaryActions;

  /// Optional trailing widgets injected via `UiSlotIds.mediaDetailActions`.
  final List<Widget> trailingSlotActionWidgets;

  @override
  Widget build(BuildContext context) {
    final MediaDetailActionData? resolvedPrimaryAction = primaryAction;
    if (resolvedPrimaryAction == null &&
        secondaryLabeledActions.isEmpty &&
        secondaryActions.isEmpty &&
        trailingSlotActionWidgets.isEmpty) {
      return const SizedBox.shrink();
    }

    return Wrap(
      spacing: OpenfinSpacing.extraSmall,
      runSpacing: OpenfinSpacing.extraSmall,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        if (resolvedPrimaryAction != null)
          GlassActionButtonWidget(
            label: resolvedPrimaryAction.label,
            icon: resolvedPrimaryAction.isLoading
                ? Icons.hourglass_top_rounded
                : resolvedPrimaryAction.icon,
            variant: resolvedPrimaryAction.variant,
            onPressed:
                (resolvedPrimaryAction.isEnabled &&
                    !resolvedPrimaryAction.isLoading)
                ? resolvedPrimaryAction.onPressed
                : null,
          ),
        for (final MediaDetailActionData labeledAction
            in secondaryLabeledActions)
          GlassActionButtonWidget(
            label: labeledAction.label,
            icon: labeledAction.isLoading
                ? Icons.hourglass_top_rounded
                : labeledAction.icon,
            variant: labeledAction.variant,
            onPressed: (labeledAction.isEnabled && !labeledAction.isLoading)
                ? labeledAction.onPressed
                : null,
          ),
        for (final MediaDetailSecondaryActionData secondaryAction
            in secondaryActions)
          GlassIconActionButtonWidget(
            icon: secondaryAction.icon,
            tooltip: secondaryAction.tooltip,
            onPressed: secondaryAction.onPressed,
            isActive: secondaryAction.isActive,
            isLoading: secondaryAction.isLoading,
            tone: secondaryAction.tone,
          ),
        ...trailingSlotActionWidgets,
      ],
    );
  }
}
