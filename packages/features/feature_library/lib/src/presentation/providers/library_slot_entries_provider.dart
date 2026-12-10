import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Family provider resolving externally injected [GlassSlotEntry] widgets for
/// Library UI slots (primarily `UiSlotIds.libraryDetail`).
///
/// Returns an empty list by default so `LibraryDetailSlotContainerWidget`
/// renders its built-in shared base detail scaffold + type-specific section
/// until downstream Issue #13 injects full Movie & Series Detail views.
final librarySlotEntriesProvider =
    Provider.family<List<GlassSlotEntry>, String>((Ref ref, String slotId) {
      return const <GlassSlotEntry>[];
    });
