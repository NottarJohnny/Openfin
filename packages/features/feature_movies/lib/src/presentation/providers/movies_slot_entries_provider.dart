import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Family provider supplying dynamically registered [GlassSlotEntry] widgets
/// for a given `UiSlotId` inside `feature_movies` (such as
/// `UiSlotIds.moviesDetail`).
///
/// Defaults to an empty list so `MoviesDetailSlotContainerWidget` falls back
/// cleanly to `MoviesTemporaryDetailPreviewWidget` until Issue #13 or an
/// external plugin injects a custom Detail section.
final moviesSlotEntriesProvider = Provider.family<List<GlassSlotEntry>, String>(
  (Ref ref, String slotId) => const <GlassSlotEntry>[],
);
