import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';
import '../../providers/feature_flags/settings_slot_entries_provider.dart';

/// Reusable scrollable tab widget for extensible **UI Components** sub-tabs
/// (**Catalogue** and **Library**).
///
/// Renders registered entries for [slotId] inside a [GlassSlotHostWidget] when
/// present, or displays a purposeful localized [GlassEmptyStateWidget] while
/// respecting the Floating Glass Dock bottom inset.
final class SettingsComponentsSlotTabWidget extends ConsumerWidget {
  /// Creates a [SettingsComponentsSlotTabWidget].
  const SettingsComponentsSlotTabWidget({
    required this.slotId,
    required this.emptyIcon,
    required this.emptyTitle,
    required this.emptyMessage,
    super.key,
  });

  /// Target extensible `UiSlotIds` identifier hosted by this tab.
  final String slotId;

  /// Leading icon shown in the empty state when no entries are registered.
  final IconData emptyIcon;

  /// Localized empty-state heading.
  final String emptyTitle;

  /// Localized empty-state explanation.
  final String emptyMessage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);
    final List<GlassSlotEntry> slotEntries = ref.watch(
      settingsSlotEntriesProvider(slotId),
    );
    final double bottomDockInset = context.openfinDockBottomInset;

    if (slotEntries.isEmpty) {
      return SingleChildScrollView(
        key: ValueKey<String>('settings_components_slot_empty_scroll_$slotId'),
        padding: EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.small,
          OpenfinSpacing.medium,
          OpenfinSpacing.medium + bottomDockInset,
        ),
        child: GlassEmptyStateWidget(
          key: ValueKey<String>('slot_empty_state_$slotId'),
          icon: emptyIcon,
          title: emptyTitle,
          message: emptyMessage,
        ),
      );
    }

    return ListView(
      key: ValueKey<String>('settings_components_slot_list_$slotId'),
      padding: EdgeInsets.fromLTRB(
        OpenfinSpacing.medium,
        OpenfinSpacing.small,
        OpenfinSpacing.medium,
        OpenfinSpacing.medium + bottomDockInset,
      ),
      children: <Widget>[
        GlassSlotHostWidget(
          slotId: slotId,
          entries: slotEntries,
          errorFallbackTitle: localizations.moduleErrorFallbackTitle,
          errorFallbackMessage: localizations.moduleErrorFallbackMessage,
          errorRetryLabel: localizations.moduleErrorRetryButton,
        ),
      ],
    );
  }
}
