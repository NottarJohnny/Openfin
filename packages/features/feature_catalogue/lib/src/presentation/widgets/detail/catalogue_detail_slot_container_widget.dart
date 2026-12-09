import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';
import '../../providers/catalogue_slot_entries_provider.dart';
import 'catalogue_temporary_detail_preview_widget.dart';

/// Official injectable Detail container hosting `UiSlotIds.catalogueDetail`.
///
/// Renders any externally registered [GlassSlotEntry] widgets for
/// `UiSlotIds.catalogueDetail` inside a fault-isolated [GlassSlotHostWidget],
/// falling back cleanly to [CatalogueTemporaryDetailPreviewWidget] wrapped in
/// [ModuleErrorBoundaryWidget] until Issue #13 plugs in the full Detail view.
final class CatalogueDetailSlotContainerWidget extends ConsumerWidget {
  /// Creates a [CatalogueDetailSlotContainerWidget].
  const CatalogueDetailSlotContainerWidget({required this.item, super.key});

  /// Currently selected Seerr catalogue item.
  final SeerrCatalogueItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final FeatureCatalogueLocalizations l10n = FeatureCatalogueLocalizations.of(
      context,
    );
    final List<GlassSlotEntry> injectedEntries = ref.watch(
      catalogueSlotEntriesProvider(UiSlotIds.catalogueDetail),
    );

    if (injectedEntries.isNotEmpty) {
      return GlassSlotHostWidget(
        slotId: UiSlotIds.catalogueDetail,
        entries: injectedEntries,
        errorFallbackTitle: l10n.catalogueErrorTitle,
        errorFallbackMessage: l10n.catalogueErrorUnexpected,
        errorRetryLabel: l10n.catalogueRetryAction,
      );
    }

    return ModuleErrorBoundaryWidget(
      moduleId: UiSlotIds.catalogueDetail,
      moduleName: item.title,
      fallbackTitle: l10n.catalogueErrorTitle,
      fallbackMessage: l10n.catalogueErrorUnexpected,
      retryLabel: l10n.catalogueRetryAction,
      builder: (BuildContext boundaryContext) {
        return CatalogueTemporaryDetailPreviewWidget(item: item);
      },
    );
  }
}
