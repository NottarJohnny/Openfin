import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Reusable scrollable Settings Detail view for extensible slot-driven
/// categories (`Integrations`, `UI Components`, and `About & Diagnostics`).
///
/// Renders [entries] inside a [GlassSlotHostWidget] (wrapping each section in
/// its own `ModuleErrorBoundaryWidget`), or displays a purposeful localized
/// [GlassEmptyStateWidget] when no sections are currently active in [slotId].
final class SettingsSlotCategoryDetailView extends StatelessWidget {
  /// Creates a [SettingsSlotCategoryDetailView].
  const SettingsSlotCategoryDetailView({
    required this.slotId,
    required this.entries,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
    this.emptyActionLabel,
    this.onEmptyActionPressed,
    super.key,
  });

  /// Target `UiSlotIds` identifier rendered by this detail view.
  final String slotId;

  /// Active [GlassSlotEntry] items currently enabled for [slotId].
  final List<GlassSlotEntry> entries;

  /// Icon displayed in the empty-state card when [entries] is empty.
  final IconData emptyIcon;

  /// Localized empty-state heading.
  final String emptyTitle;

  /// Localized empty-state explanation.
  final String emptyMessage;

  /// Optional localized empty-state CTA button label.
  final String? emptyActionLabel;

  /// Optional callback invoked when the empty-state CTA button is tapped.
  final VoidCallback? onEmptyActionPressed;

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final double bottomDockInset = context.openfinDockBottomInset;

    if (entries.isEmpty) {
      return SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium + bottomDockInset,
        ),
        child: GlassEmptyStateWidget(
          key: ValueKey<String>('slot_empty_state_$slotId'),
          icon: emptyIcon,
          title: emptyTitle,
          message: emptyMessage,
          actionLabel: emptyActionLabel,
          onActionPressed: onEmptyActionPressed,
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        GlassSlotHostWidget(
          slotId: slotId,
          entries: entries,
          errorFallbackTitle: localizations.moduleErrorFallbackTitle,
          errorFallbackMessage: localizations.moduleErrorFallbackMessage,
          errorRetryLabel: localizations.moduleErrorRetryButton,
        ),
      ],
    );
  }
}
