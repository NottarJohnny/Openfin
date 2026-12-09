import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Riverpod family provider returning externally contributed [GlassSlotEntry]
/// items registered for a given Settings `slotId` (for example,
/// `UiSlotIds.settingsIntegrations` or `UiSlotIds.settingsComponents`).
///
/// Defaults to an empty list; host app shells and tests can override this
/// provider to inject connector or UI component sections without horizontal
/// imports between feature packages.
final settingsSlotEntriesProvider =
    Provider.family<List<GlassSlotEntry>, String>((Ref ref, String slotId) {
      return const <GlassSlotEntry>[];
    });
