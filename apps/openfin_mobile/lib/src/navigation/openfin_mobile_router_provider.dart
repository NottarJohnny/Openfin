import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_movies/feature_movies.dart';
import 'package:feature_series/feature_series.dart';
import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../l10n/generated/openfin_mobile_localizations.dart';
import '../module/mobile_dock_icon_resolver.dart';
import '../module/mobile_module_registry_provider.dart';
import '../presentation/pages/openfin_modular_shell_page.dart';
import 'router_refresh_listenable.dart';

/// Riverpod provider constructing `openfin_mobile`'s dynamic [GoRouter].
///
/// ### Reactive Route Guarding
/// - Subscribes to [featureFlagsProvider] via [RouterRefreshListenable] so
///   toggling a Level-1 module flag OFF immediately redirects away from that
///   module's route to the first active dock destination (or `Settings`).
/// - Wraps every Level-1 module root inside [ModuleErrorBoundaryWidget] so a
///   runtime build crash in one module never affects the Floating Glass Dock
///   or sibling modules.
final Provider<GoRouter> openfinMobileRouterProvider = Provider<GoRouter>((
  Ref ref,
) {
  final ModuleRegistry moduleRegistry = ref.watch(mobileModuleRegistryProvider);
  final RouterRefreshListenable refreshListenable = RouterRefreshListenable();

  ref.listen<FeatureFlagsViewState>(featureFlagsProvider, (
    FeatureFlagsViewState? previousState,
    FeatureFlagsViewState nextState,
  ) {
    refreshListenable.notifyRouteGuardsChanged();
  });

  final Map<String, bool> initialFlags = ref
      .read(featureFlagsProvider)
      .effectiveFlagsMap;
  final String initialLocation = moduleRegistry.resolveFallbackRoutePath(
    effectiveFlags: initialFlags,
  );

  final GoRouter router = GoRouter(
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (BuildContext redirectContext, GoRouterState routerState) {
      final Map<String, bool> effectiveFlags = ref
          .read(featureFlagsProvider)
          .effectiveFlagsMap;
      final String targetPath = routerState.uri.path;

      if (moduleRegistry.isRouteLocationEnabled(
        routeLocation: targetPath,
        effectiveFlags: effectiveFlags,
      )) {
        return null;
      }

      // Redirect gracefully to the first enabled dock destination in canonical
      // display order (falling back to Settings when all others are disabled).
      final String fallbackRoute = moduleRegistry.resolveFallbackRoutePath(
        effectiveFlags: effectiveFlags,
      );
      if (targetPath == fallbackRoute) {
        return null;
      }
      return fallbackRoute;
    },
    routes: <RouteBase>[
      ShellRoute(
        builder:
            (
              BuildContext shellContext,
              GoRouterState shellState,
              Widget shellChild,
            ) {
              return OpenfinModularShellPage(
                currentLocation: shellState.uri.path,
                child: shellChild,
              );
            },
        routes: <RouteBase>[
          GoRoute(
            path: OpenfinRoutePaths.catalogue,
            pageBuilder: (BuildContext routeContext, GoRouterState state) {
              final OpenfinMobileLocalizations localizations =
                  OpenfinMobileLocalizations.of(routeContext);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: ModuleErrorBoundaryWidget(
                  moduleId: ModuleIds.catalogue,
                  moduleName: MobileDockIconResolver.resolveModuleName(
                    moduleId: ModuleIds.catalogue,
                    localizations: localizations,
                  ),
                  fallbackTitle: localizations.moduleErrorFallbackTitle,
                  fallbackMessage: localizations.moduleErrorFallbackMessage,
                  retryLabel: localizations.moduleErrorRetryButton,
                  builder: (BuildContext boundaryContext) =>
                      CatalogueModulePage(
                        onOpenIntegrations: () => boundaryContext.go(
                          OpenfinRoutePaths.settingsIntegrations,
                        ),
                        onOpenModulesSettings: () => boundaryContext.go(
                          OpenfinRoutePaths.settingsModules,
                        ),
                      ),
                ),
              );
            },
          ),
          GoRoute(
            path: OpenfinRoutePaths.movies,
            pageBuilder: (BuildContext routeContext, GoRouterState state) {
              final OpenfinMobileLocalizations localizations =
                  OpenfinMobileLocalizations.of(routeContext);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: ModuleErrorBoundaryWidget(
                  moduleId: ModuleIds.movies,
                  moduleName: MobileDockIconResolver.resolveModuleName(
                    moduleId: ModuleIds.movies,
                    localizations: localizations,
                  ),
                  fallbackTitle: localizations.moduleErrorFallbackTitle,
                  fallbackMessage: localizations.moduleErrorFallbackMessage,
                  retryLabel: localizations.moduleErrorRetryButton,
                  builder: (BuildContext boundaryContext) => MoviesModulePage(
                    onOpenIntegrations: () => boundaryContext.go(
                      OpenfinRoutePaths.settingsIntegrations,
                    ),
                  ),
                ),
              );
            },
          ),
          GoRoute(
            path: OpenfinRoutePaths.series,
            pageBuilder: (BuildContext routeContext, GoRouterState state) {
              final OpenfinMobileLocalizations localizations =
                  OpenfinMobileLocalizations.of(routeContext);
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: ModuleErrorBoundaryWidget(
                  moduleId: ModuleIds.series,
                  moduleName: MobileDockIconResolver.resolveModuleName(
                    moduleId: ModuleIds.series,
                    localizations: localizations,
                  ),
                  fallbackTitle: localizations.moduleErrorFallbackTitle,
                  fallbackMessage: localizations.moduleErrorFallbackMessage,
                  retryLabel: localizations.moduleErrorRetryButton,
                  builder: (BuildContext boundaryContext) => SeriesModulePage(
                    onOpenIntegrations: () => boundaryContext.go(
                      OpenfinRoutePaths.settingsIntegrations,
                    ),
                  ),
                ),
              );
            },
          ),
          GoRoute(
            path: OpenfinRoutePaths.settings,
            pageBuilder: (BuildContext routeContext, GoRouterState state) {
              final OpenfinMobileLocalizations localizations =
                  OpenfinMobileLocalizations.of(routeContext);
              final String requestedLocaleTag = _resolveRequestedLocaleTag(
                context: routeContext,
                ref: ref,
              );
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: ModuleErrorBoundaryWidget(
                  moduleId: ModuleIds.settings,
                  moduleName: MobileDockIconResolver.resolveModuleName(
                    moduleId: ModuleIds.settings,
                    localizations: localizations,
                  ),
                  fallbackTitle: localizations.moduleErrorFallbackTitle,
                  fallbackMessage: localizations.moduleErrorFallbackMessage,
                  retryLabel: localizations.moduleErrorRetryButton,
                  builder: (BuildContext boundaryContext) => SettingsModulePage(
                    requestedLocaleTag: requestedLocaleTag,
                  ),
                ),
              );
            },
            routes: <RouteBase>[
              GoRoute(
                path: ':categoryId',
                pageBuilder: (BuildContext routeContext, GoRouterState state) {
                  final OpenfinMobileLocalizations localizations =
                      OpenfinMobileLocalizations.of(routeContext);
                  final String requestedLocaleTag = _resolveRequestedLocaleTag(
                    context: routeContext,
                    ref: ref,
                  );
                  return NoTransitionPage<void>(
                    key: state.pageKey,
                    child: ModuleErrorBoundaryWidget(
                      moduleId: ModuleIds.settings,
                      moduleName: MobileDockIconResolver.resolveModuleName(
                        moduleId: ModuleIds.settings,
                        localizations: localizations,
                      ),
                      fallbackTitle: localizations.moduleErrorFallbackTitle,
                      fallbackMessage: localizations.moduleErrorFallbackMessage,
                      retryLabel: localizations.moduleErrorRetryButton,
                      builder: (BuildContext boundaryContext) =>
                          SettingsModulePage(
                            requestedLocaleTag: requestedLocaleTag,
                            initialCategoryId:
                                state.pathParameters['categoryId'],
                          ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    ],
  );

  ref.onDispose(() {
    refreshListenable.dispose();
    router.dispose();
  });

  return router;
});

String _resolveRequestedLocaleTag({
  required BuildContext context,
  required Ref ref,
}) {
  final OpenfinLanguagePreference languagePreference = ref
      .read(languagePreferenceProvider)
      .preference;
  final String? explicitLanguageCode = languagePreference.languageCode;
  if (explicitLanguageCode != null) {
    return explicitLanguageCode;
  }
  return View.of(context).platformDispatcher.locale.toLanguageTag().trim();
}
