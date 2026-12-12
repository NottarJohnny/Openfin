import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Callback signature invoked when the user activates **Watch Trailer** in a
/// Catalogue detail view.
///
/// Returning a [Future] that completes when the fullscreen `/trailer` route is
/// dismissed allows the ambient detail host to resume muted ambient playback
/// automatically on return.
typedef CatalogueOpenTrailerCallback =
    Future<void> Function(TrailerPlaybackIntent intent);

/// Overridable Riverpod provider supplying the fullscreen trailer launch
/// callback for `feature_catalogue`.
final Provider<CatalogueOpenTrailerCallback?>
catalogueOpenTrailerCallbackProvider = Provider<CatalogueOpenTrailerCallback?>(
  (Ref ref) => null,
);
