import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Riverpod provider exposing `openfin_tv`'s root [NavigatorState] key for
/// `GoRouter` and modal dialogs.
final Provider<GlobalKey<NavigatorState>> tvRootNavigatorKeyProvider =
    Provider<GlobalKey<NavigatorState>>(
      (Ref ref) =>
          GlobalKey<NavigatorState>(debugLabel: 'openfin_tv_root_navigator'),
    );
