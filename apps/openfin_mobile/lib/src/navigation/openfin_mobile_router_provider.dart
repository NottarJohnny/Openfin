import 'package:feature_catalogue/feature_catalogue.dart';
import 'package:feature_library/feature_library.dart';
import 'package:feature_player/feature_player.dart';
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
import 'mobile_root_navigator_key_provider.dart';
import 'router_refresh_listenable.dart';

/// Riverpod provider constructing `openfin_mobile`'s dynamic [GoRouter].
///
/// ### Reactive Route Guarding & VPN Deep-Linking
/// - Subscribes to [featureFlagsProvider] via [RouterRefreshListenable] so
///   toggling a Level-1 module flag OFF immediately redirects away from that
///   module's route to the first active dock destination (or `Settings`).
/// - Forwards `?tab=` query parameters (`initialIntegrationTab`) into
///   [SettingsModulePage] and routes module recovery actions to
///   `/settings/integrations?tab=network` whenever fail-closed VPN gating is
///   active.
final Provider<GoRouter> openfinMobileRouterProvider = Provider<GoRouter>((
  Ref ref,
) {
  final ModuleRegistry moduleRegistry = ref.watch(mobileModuleRegistryProvider);
  final GlobalKey<NavigatorState> rootNavigatorKey = ref.watch(
    mobileRootNavigatorKeyProvider,
  );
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
    navigatorKey: rootNavigatorKey,
    initialLocation: initialLocation,
    refreshListenable: refreshListenable,
    redirect: (BuildContext redirectContext, GoRouterState routerState) {
      final Map<String, bool> effectiveFlags = ref
          .read(featureFlagsProvider)
          .effectiveFlagsMap;
      final String targetPath = routerState.uri.path;

      if (targetPath == OpenfinRoutePaths.trailerPlayer) {
        final bool isTrailersEnabled =
            effectiveFlags[FeatureFlagIds.capabilityDetailTrailers] ?? true;
        if (isTrailersEnabled) {
          return null;
        }
      }

      if (moduleRegistry.isRouteLocationEnabled(
        routeLocation: targetPath,
        effectiveFlags: effectiveFlags,
      )) {
        return null;
      }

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
                          _resolveIntegrationsRecoveryTarget(ref),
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
            path: OpenfinRoutePaths.library,
            pageBuilder: (BuildContext routeContext, GoRouterState state) {
              final OpenfinMobileLocalizations localizations =
                  OpenfinMobileLocalizations.of(routeContext);
              final String? openItemId =
                  state.uri.queryParameters['openItemId'];
              final bool openIsSeries =
                  state.uri.queryParameters['openMediaType'] == 'tv';
              return NoTransitionPage<void>(
                key: state.pageKey,
                child: ModuleErrorBoundaryWidget(
                  moduleId: ModuleIds.library,
                  moduleName: MobileDockIconResolver.resolveModuleName(
                    moduleId: ModuleIds.library,
                    localizations: localizations,
                  ),
                  fallbackTitle: localizations.moduleErrorFallbackTitle,
                  fallbackMessage: localizations.moduleErrorFallbackMessage,
                  retryLabel: localizations.moduleErrorRetryButton,
                  builder: (BuildContext boundaryContext) => LibraryModulePage(
                    onOpenIntegrations: () => boundaryContext.go(
                      _resolveIntegrationsRecoveryTarget(ref),
                    ),
                    initialOpenItemId: openItemId,
                    initialOpenIsSeries: openIsSeries,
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
              final String? initialIntegrationTab =
                  state.uri.queryParameters[OpenfinRoutePaths
                      .settingsIntegrationsTabQueryParameter];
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
                    initialIntegrationTab: initialIntegrationTab,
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
                  final String? initialIntegrationTab =
                      state.uri.queryParameters[OpenfinRoutePaths
                          .settingsIntegrationsTabQueryParameter];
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
                            initialIntegrationTab: initialIntegrationTab,
                          ),
                    ),
                  );
                },
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: OpenfinRoutePaths.player,
        redirect: (BuildContext playerRedirectContext, GoRouterState state) {
          if (state.extra is! MediaPlaybackIntent) {
            final Map<String, bool> effectiveFlags = ref
                .read(featureFlagsProvider)
                .effectiveFlagsMap;
            return moduleRegistry.resolveFallbackRoutePath(
              effectiveFlags: effectiveFlags,
            );
          }
          return null;
        },
        pageBuilder: (BuildContext routeContext, GoRouterState state) {
          final OpenfinMobileLocalizations localizations =
              OpenfinMobileLocalizations.of(routeContext);
          final MediaPlaybackIntent intent =
              state.extra! as MediaPlaybackIntent;
          return MaterialPage<void>(
            key: state.pageKey,
            child: ModuleErrorBoundaryWidget(
              moduleId: ModuleIds.player,
              moduleName: MobileDockIconResolver.resolveModuleName(
                moduleId: ModuleIds.player,
                localizations: localizations,
              ),
              fallbackTitle: localizations.moduleErrorFallbackTitle,
              fallbackMessage: localizations.moduleErrorFallbackMessage,
              retryLabel: localizations.moduleErrorRetryButton,
              builder: (BuildContext boundaryContext) => PlayerPage(
                intent: intent,
                onClose: () {
                  if (boundaryContext.canPop()) {
                    boundaryContext.pop();
                  } else {
                    boundaryContext.go(OpenfinRoutePaths.library);
                  }
                },
                onOpenSettingsIntegrations: () =>
                    boundaryContext.go(_resolveIntegrationsRecoveryTarget(ref)),
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: OpenfinRoutePaths.trailerPlayer,
        redirect: (BuildContext trailerRedirectContext, GoRouterState state) {
          final Map<String, bool> effectiveFlags = ref
              .read(featureFlagsProvider)
              .effectiveFlagsMap;
          final bool isTrailersEnabled =
              effectiveFlags[FeatureFlagIds.capabilityDetailTrailers] ?? true;
          if (!isTrailersEnabled || state.extra is! TrailerPlaybackIntent) {
            return moduleRegistry.resolveFallbackRoutePath(
              effectiveFlags: effectiveFlags,
            );
          }
          return null;
        },
        pageBuilder: (BuildContext routeContext, GoRouterState state) {
          final OpenfinMobileLocalizations localizations =
              OpenfinMobileLocalizations.of(routeContext);
          final TrailerPlaybackIntent intent =
              state.extra! as TrailerPlaybackIntent;
          return MaterialPage<void>(
            key: state.pageKey,
            child: ModuleErrorBoundaryWidget(
              moduleId: ModuleIds.player,
              moduleName: MobileDockIconResolver.resolveModuleName(
                moduleId: ModuleIds.player,
                localizations: localizations,
              ),
              fallbackTitle: localizations.moduleErrorFallbackTitle,
              fallbackMessage: localizations.moduleErrorFallbackMessage,
              retryLabel: localizations.moduleErrorRetryButton,
              builder: (BuildContext boundaryContext) => TrailerPlayerPage(
                intent: intent,
                onClose: () {
                  if (boundaryContext.canPop()) {
                    boundaryContext.pop();
                  } else {
                    boundaryContext.go(OpenfinRoutePaths.catalogue);
                  }
                },
                onOpenSettingsIntegrations: () =>
                    boundaryContext.go(_resolveIntegrationsRecoveryTarget(ref)),
              ),
            ),
          );
        },
      ),
    ],
  );

  ref.onDispose(() {
    refreshListenable.dispose();
    router.dispose();
  });

  return router;
});

String _resolveIntegrationsRecoveryTarget(Ref ref) {
  final NetworkTransportViewState transportState = ref.read(
    networkTransportProvider,
  );
  final bool isNetworkTabEnabled = ref
      .read(featureFlagsProvider)
      .isEffectiveEnabled(
        FeatureFlagIds.sectionSettingsNetworkTransportEnabled,
      );
  if (transportState.isFailClosedGateBlocking && isNetworkTabEnabled) {
    return OpenfinRoutePaths.settingsIntegrationsNetwork;
  }
  return OpenfinRoutePaths.settingsIntegrations;
}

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
