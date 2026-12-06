import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app/playfin_mobile_app.dart';

/// Composition entrypoint launching Playfin's mobile shell inside a Riverpod
/// [ProviderScope].
void main() {
  runApp(const ProviderScope(child: PlayfinMobileApp()));
}
