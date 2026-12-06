import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../l10n/openfin_error_message_resolver.dart';
import '../../showcase/showcase_catalog_resolver.dart';
import '../../showcase/showcase_destination_id.dart';
import '../../showcase/showcase_media_item.dart';
import '../providers/bootstrap_greeting_provider.dart';
import '../providers/showcase_shell_notifier.dart';
import '../providers/theme_preferences_notifier.dart';
import '../state/showcase_shell_state.dart';
import '../state/theme_preferences_view_state.dart';
import '../widgets/showcase_media_tab_view.dart';
import '../widgets/showcase_settings_tab_view.dart';

/// Root interactive **Dark Cinema + Liquid Glass** shell for Openfin Mobile.
///
/// Hosts [GlassAmbientBackdropWidget] (`Layer 0`), [GlassDockInsetScope], an
/// `IndexedStack` of the 4 preview destinations (`Catalogue`, `Movies`,
/// `Series`, `Settings` — `Layer 1`), non-blocking Glass error banners, and the
/// ultra-compact [FloatingGlassDockWidget] (`Layer 2`).
final class OpenfinShowcaseShellPage extends ConsumerStatefulWidget {
  /// Creates an [OpenfinShowcaseShellPage].
  const OpenfinShowcaseShellPage({required this.requestedLocaleTag, super.key});

  /// Originally requested OS or overridden locale tag forwarded to
  /// `openfin_core` for local greeting & fallback diagnostics.
  final String requestedLocaleTag;

  @override
  ConsumerState<OpenfinShowcaseShellPage> createState() =>
      _OpenfinShowcaseShellPageState();
}

final class _OpenfinShowcaseShellPageState
    extends ConsumerState<OpenfinShowcaseShellPage> {
  /// Subtle dark-mode ambient glow alpha applied when harmonizing the backdrop
  /// with a selected media item's artwork palette.
  static const double _darkMediaGlowAlpha = 0.22;

  /// Subtle light-mode ambient glow alpha applied when harmonizing the backdrop
  /// with a selected media item's artwork palette.
  static const double _lightMediaGlowAlpha = 0.16;

  /// Attenuation factor scaling the secondary artwork glow below the primary
  /// media glow so ambient lighting retains directional hierarchy.
  static const double _secondaryMediaGlowScale = 0.85;

  /// Attenuation factor scaling the tertiary lower-dock artwork glow for
  /// balanced cinematic depth.
  static const double _tertiaryMediaGlowScale = 0.75;

  OpenfinBreakpoint? _lastObservedBreakpoint;
  bool _isGreetingErrorDismissed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final OpenfinBreakpoint currentBreakpoint = context.openfinBreakpoint;
    final OpenfinBreakpoint? previousBreakpoint = _lastObservedBreakpoint;
    _lastObservedBreakpoint = currentBreakpoint;

    // Schedule Riverpod state synchronization after the current frame so
    // rotating or resizing across `compact` <-> `medium`/`expanded` never
    // mutates providers during widget build/layout.
    if (previousBreakpoint == null) {
      if (currentBreakpoint.isSplitLayout) {
        WidgetsBinding.instance.addPostFrameCallback((Duration _) {
          if (!mounted) {
            return;
          }
          ref
              .read(showcaseShellProvider.notifier)
              .ensureDefaultSelectionForSplitViewport(currentBreakpoint);
        });
      }
      return;
    }

    if (previousBreakpoint != currentBreakpoint) {
      WidgetsBinding.instance.addPostFrameCallback((Duration _) {
        if (!mounted) {
          return;
        }
        ref
            .read(showcaseShellProvider.notifier)
            .handleBreakpointTransition(
              previousBreakpoint: previousBreakpoint,
              nextBreakpoint: currentBreakpoint,
            );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ShowcaseShellState shellState = ref.watch(showcaseShellProvider);
    final ThemePreferencesViewState themeState = ref.watch(
      themePreferencesProvider,
    );
    final AsyncValue<ObjectResult<BootstrapGreeting>> greetingAsync = ref.watch(
      bootstrapGreetingProvider(widget.requestedLocaleTag),
    );
    final OpenfinBreakpoint activeBreakpoint = context.openfinBreakpoint;
    final double reservedDockHeight =
        FloatingGlassDockWidget.totalReservedHeight(context);

    final OpenfinError? activeError = _resolveActiveError(
      themeState: themeState,
      greetingAsync: greetingAsync,
    );
    final GlassAmbientPalette? contextualAmbientPalette =
        _resolveContextualAmbientPalette(
          context: context,
          localizations: localizations,
          shellState: shellState,
          activeBreakpoint: activeBreakpoint,
        );

    final List<GlassDockDestination> dockDestinations = _buildDockDestinations(
      localizations,
    );

    return Scaffold(
      body: GlassAmbientBackdropWidget(
        overridePalette: contextualAmbientPalette,
        child: GlassDockInsetScope(
          bottomInset: reservedDockHeight,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Column(
                children: <Widget>[
                  if (activeError != null)
                    _buildActiveErrorBanner(
                      localizations: localizations,
                      activeError: activeError,
                      themeState: themeState,
                    ),
                  Expanded(
                    child: IndexedStack(
                      index: shellState.activeDestination.index,
                      children: <Widget>[
                        ShowcaseMediaTabView(
                          destination: ShowcaseDestinationId.catalogue,
                          title: localizations.dockDestinationCatalogue,
                          subtitle: localizations.showcaseCatalogueSubtitle,
                        ),
                        ShowcaseMediaTabView(
                          destination: ShowcaseDestinationId.movies,
                          title: localizations.dockDestinationMovies,
                          subtitle: localizations.showcaseMoviesSubtitle,
                        ),
                        ShowcaseMediaTabView(
                          destination: ShowcaseDestinationId.series,
                          title: localizations.dockDestinationSeries,
                          subtitle: localizations.showcaseSeriesSubtitle,
                        ),
                        ShowcaseSettingsTabView(
                          requestedLocaleTag: widget.requestedLocaleTag,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: FloatingGlassDockWidget(
                  destinations: dockDestinations,
                  selectedIndex: shellState.activeDestination.index,
                  onDestinationSelected: (int destinationIndex) {
                    final ShowcaseDestinationId selectedDestination =
                        ShowcaseDestinationId.values[destinationIndex];
                    ref
                        .read(showcaseShellProvider.notifier)
                        .selectDestination(
                          destination: selectedDestination,
                          activeBreakpoint: activeBreakpoint,
                        );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<GlassDockDestination> _buildDockDestinations(
    OpenfinMobileLocalizations localizations,
  ) {
    return <GlassDockDestination>[
      GlassDockDestination(
        id: ShowcaseDestinationId.catalogue.name,
        icon: Icons.explore_outlined,
        selectedIcon: Icons.explore_rounded,
        label: localizations.dockDestinationCatalogue,
        semanticsLabel: localizations.dockDestinationSemantics(
          localizations.dockDestinationCatalogue,
        ),
      ),
      GlassDockDestination(
        id: ShowcaseDestinationId.movies.name,
        icon: Icons.movie_outlined,
        selectedIcon: Icons.movie_rounded,
        label: localizations.dockDestinationMovies,
        semanticsLabel: localizations.dockDestinationSemantics(
          localizations.dockDestinationMovies,
        ),
      ),
      GlassDockDestination(
        id: ShowcaseDestinationId.series.name,
        icon: Icons.tv_outlined,
        selectedIcon: Icons.tv_rounded,
        label: localizations.dockDestinationSeries,
        semanticsLabel: localizations.dockDestinationSemantics(
          localizations.dockDestinationSeries,
        ),
      ),
      GlassDockDestination(
        id: ShowcaseDestinationId.settings.name,
        icon: Icons.settings_outlined,
        selectedIcon: Icons.settings_rounded,
        label: localizations.dockDestinationSettings,
        semanticsLabel: localizations.dockDestinationSemantics(
          localizations.dockDestinationSettings,
        ),
      ),
    ];
  }

  /// Derives a subtle ambient backdrop override tinted to the currently active
  /// media item so Glass panes reflect selected artwork, while keeping the
  /// user's 3-role accent palette directly visible on the `Settings` tab.
  GlassAmbientPalette? _resolveContextualAmbientPalette({
    required BuildContext context,
    required OpenfinMobileLocalizations localizations,
    required ShowcaseShellState shellState,
    required OpenfinBreakpoint activeBreakpoint,
  }) {
    final ShowcaseDestinationId activeTab = shellState.activeDestination;
    if (activeTab == ShowcaseDestinationId.settings) {
      return null;
    }

    final bool isDetailShowing =
        activeBreakpoint.isSplitLayout ||
        shellState.isCompactDetailOpen(activeTab);
    if (!isDetailShowing) {
      return null;
    }

    final List<ShowcaseMediaItem> mediaItems =
        ShowcaseCatalogResolver.resolveMediaItems(
          localizations: localizations,
          destination: activeTab,
        );
    final String? targetId =
        shellState.selectedItemIdFor(activeTab) ??
        (mediaItems.isNotEmpty ? mediaItems.first.id : null);
    if (targetId == null) {
      return null;
    }

    ShowcaseMediaItem? selectedItem;
    for (final ShowcaseMediaItem candidate in mediaItems) {
      if (candidate.id == targetId) {
        selectedItem = candidate;
        break;
      }
    }
    if (selectedItem == null) {
      return null;
    }

    final double glowAlpha = Theme.of(context).brightness == Brightness.dark
        ? _darkMediaGlowAlpha
        : _lightMediaGlowAlpha;

    return GlassAmbientPalette(
      primaryGlowColor: selectedItem.primaryArtworkColor.withValues(
        alpha: glowAlpha,
      ),
      secondaryGlowColor: selectedItem.secondaryArtworkColor.withValues(
        alpha: glowAlpha * _secondaryMediaGlowScale,
      ),
      tertiaryGlowColor: selectedItem.tertiaryArtworkColor.withValues(
        alpha: glowAlpha * _tertiaryMediaGlowScale,
      ),
    );
  }

  Widget _buildActiveErrorBanner({
    required OpenfinMobileLocalizations localizations,
    required OpenfinError activeError,
    required ThemePreferencesViewState themeState,
  }) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          OpenfinSpacing.medium,
          OpenfinSpacing.extraSmall,
          OpenfinSpacing.medium,
          0,
        ),
        child: GlassNoticeBannerWidget(
          title: localizations.errorBannerTitle,
          message: OpenfinErrorMessageResolver.resolve(
            localizations: localizations,
            error: activeError,
          ),
          tone: GlassStatusTone.danger,
          icon: Icons.error_outline_rounded,
          dismissLabel: localizations.errorBannerDismissButton,
          onDismiss: () => _dismissActiveError(themeState),
        ),
      ),
    );
  }

  OpenfinError? _resolveActiveError({
    required ThemePreferencesViewState themeState,
    required AsyncValue<ObjectResult<BootstrapGreeting>> greetingAsync,
  }) {
    if (themeState.lastError != null) {
      return themeState.lastError;
    }
    if (_isGreetingErrorDismissed) {
      return null;
    }
    return greetingAsync.when(
      data: (ObjectResult<BootstrapGreeting> result) =>
          result.isFailure ? result.error : null,
      loading: () => null,
      error: (Object errorObject, StackTrace stackTrace) => const OpenfinError(
        code: OpenfinErrorCodes.unexpected,
        localizationKey: OpenfinErrorLocalizationKeys.unexpected,
        technicalMessage: 'Unexpected failure loading local greeting.',
      ),
    );
  }

  void _dismissActiveError(ThemePreferencesViewState themeState) {
    if (themeState.lastError != null) {
      ref.read(themePreferencesProvider.notifier).dismissError();
      return;
    }
    setState(() {
      _isGreetingErrorDismissed = true;
    });
  }
}
