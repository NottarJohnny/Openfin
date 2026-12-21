import 'package:material_ui/material_ui.dart';

/// Minimal no-op [RouteInformationParser] test double paired with
/// [SinglePageTestRouterDelegate] in `openfin_design_system` widget tests.
final class NoopTestRouteInformationParser
    extends RouteInformationParser<Object> {
  /// Creates a [NoopTestRouteInformationParser].
  const NoopTestRouteInformationParser();

  @override
  Future<Object> parseRouteInformation(
    RouteInformation routeInformation,
  ) async {
    return const Object();
  }
}
