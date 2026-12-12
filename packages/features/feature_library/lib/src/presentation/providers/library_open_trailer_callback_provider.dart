import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openfin_core/openfin_core.dart';

/// Callback signature invoked when the user activates **Watch Trailer** in a
/// Library detail view.
typedef LibraryOpenTrailerCallback =
    Future<void> Function(TrailerPlaybackIntent intent);

/// Overridable Riverpod provider supplying the fullscreen trailer launch
/// callback for `feature_library`.
final Provider<LibraryOpenTrailerCallback?> libraryOpenTrailerCallbackProvider =
    Provider<LibraryOpenTrailerCallback?>((Ref ref) => null);
