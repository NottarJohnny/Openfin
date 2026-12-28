import 'package:material_ui/material_ui.dart';

/// Minimal single-page [RouterDelegate] test double for exercising
/// [Router]-backed [BackButtonListener] and [PopScope] interactions in
/// `openfin_design_system` widget tests.
final class SinglePageTestRouterDelegate extends RouterDelegate<Object>
    with ChangeNotifier, PopNavigatorRouterDelegateMixin<Object> {
  /// Creates a [SinglePageTestRouterDelegate] rendering [pageBuilder] as its
  /// sole navigator page.
  SinglePageTestRouterDelegate({required this.pageBuilder});

  /// Builder supplying the single mounted test page subtree.
  final WidgetBuilder pageBuilder;

  @override
  final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return Navigator(
      key: navigatorKey,
      pages: <Page<Object?>>[
        MaterialPage<void>(child: Builder(builder: pageBuilder)),
      ],
      onDidRemovePage: (Page<Object?> page) {},
    );
  }

  @override
  Future<void> setNewRoutePath(Object configuration) async {}
}
