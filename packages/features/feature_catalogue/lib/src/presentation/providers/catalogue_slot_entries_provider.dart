import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Extensible UI slot provider allowing the app shell or downstream modules
/// (such as Issue #13 for `UiSlotIds.catalogueDetail` or future custom
/// `UiSlotIds.catalogueForYouSections` sections) to inject [GlassSlotEntry]
/// widgets into `feature_catalogue` without horizontal feature imports.
final catalogueSlotEntriesProvider =
    Provider.family<List<GlassSlotEntry>, String>((Ref ref, String slotId) {
      return const <GlassSlotEntry>[];
    });
