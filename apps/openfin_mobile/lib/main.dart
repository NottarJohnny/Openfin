import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'src/app/openfin_mobile_app.dart';

/// Composition entrypoint launching Openfin's mobile shell inside a Riverpod
/// [ProviderScope].
void main() {
  runApp(const ProviderScope(child: OpenfinMobileApp()));
}
