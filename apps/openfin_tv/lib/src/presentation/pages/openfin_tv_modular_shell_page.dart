import 'dart:async';

import 'package:feature_settings/feature_settings.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_tv_localizations.dart';
import '../../module/tv_module_registry_provider.dart';
import '../../module/tv_navigation_destination_resolver.dart';
import '../providers/tv_ambient_trailer_focus_coordinator_provider.dart';
import '../widgets/tv_shell_error_banner_widget.dart';

/// 10-foot living-room composition shell for `apps/openfin_tv`.
///
/// ### GPU Blur Budget (`<= 2` Simultaneous `BackdropFilter` Layers)
/// - `Layer 0`: [GlassAmbientBackdropWidget] (0 blur)
/// - `Layer 1`: Active routed module's `GlassSurfaceWidget` (`Catalogue`,
///   `Library`, or `Settings`)
/// - `Layer 2`: [GlassNavigationRailWidget] (`GlassSurfaceLevel.dock`)
///
/// ### Layered `BACK` State Machine & Directional Focus Coordination
/// 1. **Soft Keyboard (IME)**: Dismissed natively by Android OS before Flutter
///    receives `BACK`.
/// 2. **Dialogs / Popovers / Fullscreen `/player` or `/trailer` Routes**:
///    Popped by the root [Navigator] before this shell's [PopScope] runs.
/// 3. **Expanded Search Bar (`GlassBrowseTopControlBarWidget`) & Fullscreen
///    Media Detail (`AdaptiveExpandableDetailScaffold`)**: Inner [PopScope]s
///    intercept `BACK` first and restore D-Pad focus to the originating trigger
///    or media card.
/// 4. **Page Content (`!_railFocusScopeNode.hasFocus`)**: This shell intercepts
///    `BACK` and transfers focus cleanly to [_railFocusScopeNode], expanding
///    the collapsible Left Glass Navigation Rail.
/// 5. **Left Glass Navigation Rail (`_railFocusScopeNode.hasFocus`)**: Opens
///    a localized **Exit Openfin?** [GlassConfirmationDialogWidget] with Cancel
///    auto-focused, guarded by [_isExitDialogOpen] so rapid `BACK` presses
///    never stack dialogs or exit silently.
///
/// Pressing D-Pad `LEFT` while already at the leftmost interactive element of
/// [_contentFocusScopeNode] also transfers focus into [_railFocusScopeNode].
final class OpenfinTvModularShellPage extends ConsumerStatefulWidget {
  /// Creates an [OpenfinTvModularShellPage].
  const OpenfinTvModularShellPage({
    required this.currentLocation,
    required this.child,
    this.onConfirmExit,
    super.key,
  });

  /// Active GoRouter location path highlighting the matching rail destination.
  final String currentLocation;

  /// Active Level-1 module subtree supplied by `GoRouter`'s `ShellRoute`.
  final Widget child;

  /// Optional test seam overriding `SystemNavigator.pop()` when the user
  /// confirms **Exit** inside the Exit Openfin dialog.
  final Future<void> Function()? onConfirmExit;

  @override
  ConsumerState<OpenfinTvModularShellPage> createState() =>
      _OpenfinTvModularShellPageState();
}

final class _OpenfinTvModularShellPageState
    extends ConsumerState<OpenfinTvModularShellPage> {
  /// Optical brand mark size rendered at the top of the Left Glass Navigation
  /// Rail (`36dp` fits cleanly inside the `76dp` collapsed rail width).
  static const double _railBrandIconSize = 36.0;

  late final FocusScopeNode _railFocusScopeNode;
  late final FocusScopeNode _contentFocusScopeNode;
  bool _isExitDialogOpen = false;
  bool _isLeafFocusRecoveryScheduled = false;
  String? _pendingRailFocusRoutePath;

  @override
  void initState() {
    super.initState();
    _railFocusScopeNode = FocusScopeNode(
      debugLabel: 'openfin_tv_navigation_rail_scope',
    );
    _contentFocusScopeNode = FocusScopeNode(
      debugLabel: 'openfin_tv_content_scope',
    );
    FocusManager.instance.addListener(_handleGlobalFocusChanged);
    // WHY: On TV cold start, `FocusScope(autofocus: true)` lands on the bare
    // `_contentFocusScopeNode` with zero visible focus ring unless an
    // interactive descendant claims focus. Advance focus to the first
    // interactive control after the initial frame settles.
    _scheduleEnsureContentLeafFocus();
  }

  @override
  void didUpdateWidget(covariant OpenfinTvModularShellPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    // WHY: When the active route changes (for example via live module flag
    // redirect or Rail activation), ensure the newly mounted destination lands
    // focus on an interactive descendant instead of a bare FocusScopeNode.
    if (oldWidget.currentLocation != widget.currentLocation) {
      if (_pendingRailFocusRoutePath != null) {
        // WHY: `_contentFocusScopeNode` temporarily blocks focus stealing while
        // `GoRouter`'s inner `ShellRoute` Navigator mounts the new `ModalRoute`
        // (whose `_ModalScopeState` runs `FocusScope(autofocus: true)`). Once
        // that commit frame settles, re-enable content focusability while
        // keeping primary focus smoothly inside `_railFocusScopeNode`.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (_pendingRailFocusRoutePath == null || !mounted) {
            return;
          }
          setState(() {
            _pendingRailFocusRoutePath = null;
          });
        });
      } else if (!_railFocusScopeNode.hasFocus) {
        _scheduleEnsureContentLeafFocus();
      }
    }
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_handleGlobalFocusChanged);
    _railFocusScopeNode.dispose();
    _contentFocusScopeNode.dispose();
    super.dispose();
  }

  void _focusNavigationRail() {
    if (!mounted || _railFocusScopeNode.context == null) {
      return;
    }
    _railFocusScopeNode.requestFocus();
  }

  void _focusPageContent() {
    if (_pendingRailFocusRoutePath != null && mounted) {
      // If a route-swap frame is still locking content focusability, unlock it
      // via setState (which schedules a frame) and transfer focus immediately
      // after that frame commits.
      setState(() {
        _pendingRailFocusRoutePath = null;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _contentFocusScopeNode.context != null) {
          _focusScopeOrFirstDescendant(_contentFocusScopeNode);
        }
      });
      return;
    }
    _pendingRailFocusRoutePath = null;
    if (!mounted || _contentFocusScopeNode.context == null) {
      return;
    }
    // WHY: When exiting the rail via D-Pad `RIGHT` (no InkWell ripple / no
    // setState), scheduling `addPostFrameCallback` without scheduling a frame
    // leaves focus stranded in the rail. Focusing synchronously moves focus
    // into page content immediately on the first `RIGHT` press.
    _focusScopeOrFirstDescendant(_contentFocusScopeNode);
  }

  /// Observes [FocusManager] so that whenever an async state swap inside the
  /// active page (such as credential restoration replacing a recovery screen
  /// with Catalogue or Library) unmounts the focused widget and drops primary
  /// focus onto a bare [FocusScopeNode], focus recovers onto the first live
  /// interactive descendant inside [_contentFocusScopeNode].
  void _handleGlobalFocusChanged() {
    if (!mounted ||
        _railFocusScopeNode.hasFocus ||
        _pendingRailFocusRoutePath != null ||
        _isExitDialogOpen) {
      return;
    }
    final FocusNode? currentFocus = FocusManager.instance.primaryFocus;
    if (currentFocus != null && currentFocus is! FocusScopeNode) {
      return;
    }
    _scheduleEnsureContentLeafFocus();
  }

  void _scheduleEnsureContentLeafFocus() {
    if (_isLeafFocusRecoveryScheduled || _pendingRailFocusRoutePath != null) {
      return;
    }
    _isLeafFocusRecoveryScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _isLeafFocusRecoveryScheduled = false;
      if (!mounted ||
          _railFocusScopeNode.hasFocus ||
          _pendingRailFocusRoutePath != null ||
          _isExitDialogOpen ||
          _contentFocusScopeNode.context == null) {
        return;
      }
      final ModalRoute<Object?>? activeRoute = ModalRoute.of(context);
      if (activeRoute != null && !activeRoute.isCurrent) {
        return;
      }
      final FocusNode? currentFocus = FocusManager.instance.primaryFocus;
      if (currentFocus == null || currentFocus is FocusScopeNode) {
        _focusScopeOrFirstDescendant(_contentFocusScopeNode);
      }
    });
  }

  /// Returns `true` when [node] is still attached to a mounted parent scope
  /// and eligible to receive D-Pad focus.
  bool _isLiveFocusableNode(FocusNode? node) {
    return node != null &&
        node is! FocusScopeNode &&
        node.canRequestFocus &&
        !node.skipTraversal &&
        node.parent != null &&
        (node.context?.mounted ?? false);
  }

  /// Transfers focus into [scopeNode] and advances onto a live interactive
  /// descendant whenever [scopeNode] has no remembered non-scope focused child,
  /// preventing invisible bare-[FocusScopeNode] landings on TV cold start and
  /// Rail-to-content transitions.
  void _focusScopeOrFirstDescendant(FocusScopeNode scopeNode) {
    if (scopeNode.context == null) {
      return;
    }

    FocusNode? rememberedLeaf = scopeNode.focusedChild;
    while (rememberedLeaf is FocusScopeNode) {
      rememberedLeaf = rememberedLeaf.focusedChild;
    }
    if (_isLiveFocusableNode(rememberedLeaf)) {
      rememberedLeaf!.requestFocus();
      return;
    }

    for (final FocusNode descendant in scopeNode.traversalDescendants) {
      if (_isLiveFocusableNode(descendant)) {
        descendant.requestFocus();
        return;
      }
    }

    if (!scopeNode.hasFocus) {
      scopeNode.requestFocus();
    }
  }

  /// Handles `LEFT` edge escape from [_contentFocusScopeNode] into
  /// [_railFocusScopeNode].
  ///
  /// Allows text-cursor movement inside `EditableText` fields and horizontal
  /// traversal between cards/controls within the active page; only transfers
  /// focus to the Left Glass Navigation Rail once no focusable sibling exists
  /// further to the left inside the content scope.
  KeyEventResult _handleContentKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent ||
        event.logicalKey != LogicalKeyboardKey.arrowLeft) {
      return KeyEventResult.ignored;
    }
    final FocusNode? currentFocus = FocusManager.instance.primaryFocus;
    if (currentFocus?.context?.widget is EditableText) {
      return KeyEventResult.ignored;
    }
    final bool movedWithinContent =
        currentFocus?.focusInDirection(TraversalDirection.left) ?? false;
    if (movedWithinContent) {
      return KeyEventResult.handled;
    }
    _focusNavigationRail();
    return KeyEventResult.handled;
  }

  /// Bridges hardware/emulator `LogicalKeyboardKey.goBack` and Bluetooth
  /// keyboard `LogicalKeyboardKey.escape` into the active `Router`'s
  /// [BackButtonDispatcher] chain (falling back to `routerDelegate.popRoute()`
  /// or [Navigator.maybePop]) so nested `ShellRoute` `PopScope` layers
  /// (expanded search, fullscreen media detail) always unwind strictly before
  /// the outer TV shell.
  KeyEventResult _handleGlobalBackKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.goBack ||
            event.logicalKey == LogicalKeyboardKey.escape)) {
      final Router<Object?>? router = Router.maybeOf(context);
      final BackButtonDispatcher? backButtonDispatcher =
          router?.backButtonDispatcher;
      if (backButtonDispatcher != null) {
        unawaited(
          backButtonDispatcher.invokeCallback(Future<bool>.value(false)),
        );
      } else if (router != null) {
        unawaited(router.routerDelegate.popRoute());
      } else {
        unawaited(Navigator.maybePop(context));
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  Future<void> _handleShellBackPressed(bool didPop, Object? popResult) async {
    if (didPop || !mounted) {
      return;
    }

    // Step 4 of layered BACK: if focus is still inside page content, move
    // focus cleanly to the Left Glass Navigation Rail first.
    if (!_railFocusScopeNode.hasFocus) {
      _focusNavigationRail();
      return;
    }

    // Step 5 of layered BACK: guard against rapid BACK presses stacking
    // multiple Exit confirmation dialogs or exiting silently.
    if (_isExitDialogOpen) {
      return;
    }

    _isExitDialogOpen = true;
    final OpenfinTvLocalizations localizations = OpenfinTvLocalizations.of(
      context,
    );
    try {
      final bool shouldExit = await GlassConfirmationDialogWidget.show(
        context: context,
        title: localizations.exitAppDialogTitle,
        message: localizations.exitAppDialogMessage,
        cancelLabel: localizations.exitAppDialogCancelAction,
        confirmLabel: localizations.exitAppDialogConfirmAction,
        icon: Icons.power_settings_new_rounded,
      );
      if (shouldExit && mounted) {
        if (widget.onConfirmExit != null) {
          await widget.onConfirmExit!();
        } else {
          await SystemNavigator.pop();
        }
      }
    } finally {
      _isExitDialogOpen = false;
      if (mounted) {
        _focusNavigationRail();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final OpenfinTvLocalizations localizations = OpenfinTvLocalizations.of(
      context,
    );
    final ModuleRegistry moduleRegistry = ref.watch(tvModuleRegistryProvider);
    final List<OpenfinModuleDescriptor> registeredModules =
        moduleRegistry.registeredModules;

    // WHY: Watch strictly Level-1 module flags plus the two TV shell layout
    // flags (`overscan_safe_area`, `collapsible_navigation_rail`) so toggling
    // unrelated Level-2 sections never rebuilds the outer TV shell chrome.
    final ({
      String moduleSignature,
      bool isOverscanEnabled,
      bool isCollapsibleRailEnabled,
    })
    shellFlags = ref.watch(
      featureFlagsProvider.select((FeatureFlagsViewState flagsState) {
        final StringBuffer signatureBuffer = StringBuffer();
        for (final OpenfinModuleDescriptor module in registeredModules) {
          signatureBuffer
            ..write(module.featureFlagId)
            ..write('=')
            ..write(flagsState.isEffectiveEnabled(module.featureFlagId) ? 1 : 0)
            ..write(';');
        }
        return (
          moduleSignature: signatureBuffer.toString(),
          isOverscanEnabled: flagsState.isEffectiveEnabled(
            FeatureFlagIds.tvFeatureOverscanSafeArea,
          ),
          isCollapsibleRailEnabled: flagsState.isEffectiveEnabled(
            FeatureFlagIds.tvFeatureCollapsibleNavigationRail,
          ),
        );
      }),
    );

    final Map<String, bool> effectiveFlagsMap = ref
        .read(featureFlagsProvider)
        .effectiveFlagsMap;
    final List<OpenfinModuleDescriptor> activeModules = moduleRegistry
        .resolveActiveDockModules(effectiveFlags: effectiveFlagsMap);

    final List<GlassDockDestination> railDestinations = <GlassDockDestination>[
      for (final OpenfinModuleDescriptor module in activeModules)
        TvNavigationDestinationResolver.resolveDestination(
          module: module,
          localizations: localizations,
        ),
    ];

    final OpenfinModuleDescriptor? matchedModule = moduleRegistry
        .findModuleForRouteLocation(widget.currentLocation);
    final int matchedIndex = matchedModule == null
        ? 0
        : activeModules.indexWhere(
            (OpenfinModuleDescriptor module) => module.id == matchedModule.id,
          );
    final int selectedIndex = matchedIndex >= 0 ? matchedIndex : 0;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, Object? popResult) {
        unawaited(_handleShellBackPressed(didPop, popResult));
      },
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: _handleGlobalBackKeyEvent,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: GlassAmbientBackdropWidget(
            // TV uses a Left Glass Navigation Rail rather than a bottom dock,
            // so scrollable content needs zero bottom dock clearance.
            child: GlassDockInsetScope(
              bottomInset: 0.0,
              child: GlassTvOverscanFrameWidget(
                key: const ValueKey<String>('tv_shell_overscan_frame'),
                isOverscanEnabled: shellFlags.isOverscanEnabled,
                child: Padding(
                  padding: const EdgeInsets.all(OpenfinSpacing.small),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      RepaintBoundary(
                        child: GlassNavigationRailWidget(
                          key: const ValueKey<String>(
                            'tv_shell_navigation_rail',
                          ),
                          destinations: railDestinations,
                          selectedIndex: selectedIndex,
                          isCollapsible: shellFlags.isCollapsibleRailEnabled,
                          railFocusScopeNode: _railFocusScopeNode,
                          semanticsLabel:
                              localizations.navigationRailSemanticsLabel,
                          header: ClipRRect(
                            borderRadius: OpenfinRadius.small,
                            child: Image.asset(
                              'assets/icons/openfin_icon_tv.png',
                              width: _railBrandIconSize,
                              height: _railBrandIconSize,
                              fit: BoxFit.cover,
                              errorBuilder:
                                  (
                                    BuildContext iconContext,
                                    Object error,
                                    StackTrace? stackTrace,
                                  ) {
                                    return Icon(
                                      Icons.live_tv_rounded,
                                      size: OpenfinSpacing.standardIconSize,
                                      color: Theme.of(
                                        iconContext,
                                      ).colorScheme.primary,
                                    );
                                  },
                            ),
                          ),
                          onDestinationSelected: (int tappedIndex) {
                            if (tappedIndex < 0 ||
                                tappedIndex >= activeModules.length) {
                              return;
                            }
                            final OpenfinModuleDescriptor targetModule =
                                activeModules[tappedIndex];
                            final bool shouldKeepFocusInRail =
                                _railFocusScopeNode.hasFocus &&
                                targetModule.routePath !=
                                    widget.currentLocation;
                            if (tappedIndex != selectedIndex) {
                              ref
                                  .read(
                                    tvAmbientTrailerFocusCoordinatorProvider,
                                  )
                                  .notifyFocusLost();
                            }
                            if (shouldKeepFocusInRail) {
                              setState(() {
                                _pendingRailFocusRoutePath =
                                    targetModule.routePath;
                              });
                            }
                            context.go(targetModule.routePath);
                          },
                          onExitRailToContent: _focusPageContent,
                        ),
                      ),
                      const SizedBox(width: OpenfinSpacing.medium),
                      Expanded(
                        child: FocusScope(
                          node: _contentFocusScopeNode,
                          autofocus: true,
                          canRequestFocus: _pendingRailFocusRoutePath == null,
                          descendantsAreFocusable:
                              _pendingRailFocusRoutePath == null,
                          onKeyEvent: _handleContentKeyEvent,
                          child: Stack(
                            fit: StackFit.expand,
                            children: <Widget>[
                              Positioned.fill(child: widget.child),
                              const Positioned(
                                top: 0,
                                left: 0,
                                right: 0,
                                child: TvShellErrorBannerWidget(),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
