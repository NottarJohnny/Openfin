import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';
import '../../providers/catalogue_ambient_trailer_dependencies_provider.dart';

/// Thin stateful lifecycle bridge owning an [AmbientTrailerPlaybackController]
/// for Catalogue (Seerr) Movie & Series detail views.
///
/// Observes [WidgetsBindingObserver] app lifecycle transitions, OS Reduced
/// Motion (`context.isReducedMotionActive`), and live trailer feature flags,
/// emitting a pure-UI [MediaDetailAmbientHeaderData] to [builder].
final class CatalogueAmbientTrailerHostWidget extends ConsumerStatefulWidget {
  /// Creates a [CatalogueAmbientTrailerHostWidget].
  const CatalogueAmbientTrailerHostWidget({
    required this.trailer,
    required this.isTrailersCapabilityEnabled,
    required this.isAutoplayEnabled,
    required this.builder,
    super.key,
  });

  /// Prioritized Seerr trailer candidate for the active detail item, or `null`
  /// when no trailer is available.
  final MediaTrailerSource? trailer;

  /// Live state of `FeatureFlagIds.capabilityDetailTrailers`.
  final bool isTrailersCapabilityEnabled;

  /// Live state of `FeatureFlagIds.detailFeatureBackgroundTrailerAutoplay`.
  final bool isAutoplayEnabled;

  /// Builder receiving the live [MediaDetailAmbientHeaderData] (or `null` when
  /// trailers are disabled/unavailable) plus focus-suspension callbacks used
  /// before and after launching fullscreen playback.
  final Widget Function(
    BuildContext context,
    MediaDetailAmbientHeaderData? ambientHeaderData,
    Future<void> Function() pauseForExternalNavigation,
    Future<void> Function() resumeAfterExternalNavigation,
  )
  builder;

  @override
  ConsumerState<CatalogueAmbientTrailerHostWidget> createState() =>
      _CatalogueAmbientTrailerHostWidgetState();
}

final class _CatalogueAmbientTrailerHostWidgetState
    extends ConsumerState<CatalogueAmbientTrailerHostWidget>
    with WidgetsBindingObserver {
  AmbientTrailerPlaybackController? _controller;
  StreamSubscription<AmbientTrailerPlaybackState>? _stateSubscription;
  AmbientTrailerPlaybackState _ambientState =
      AmbientTrailerPlaybackState.initial;
  bool _isReducedMotionActive = false;
  bool _hasSyncedInitialDependencies = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final CatalogueAmbientTrailerDependencies dependencies = ref.read(
      catalogueAmbientTrailerDependenciesProvider,
    );
    _controller = AmbientTrailerPlaybackController(
      streamResolverService: dependencies.streamResolverService,
      playerEngineFactory: dependencies.playerEngineFactory,
      focusCoordinator: dependencies.focusCoordinator,
    );
    _stateSubscription = _controller!.stateStream.listen((
      AmbientTrailerPlaybackState nextState,
    ) {
      if (!mounted) {
        return;
      }
      setState(() {
        _ambientState = nextState;
      });
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool nextReducedMotion = context.isReducedMotionActive;
    // WHY: Guard against redundant `configure()` calls on unrelated
    // InheritedWidget rebuilds (theme/locale/MediaQuery insets) when OS
    // reduced-motion state has not actually changed.
    if (_hasSyncedInitialDependencies &&
        nextReducedMotion == _isReducedMotionActive) {
      return;
    }
    _hasSyncedInitialDependencies = true;
    _isReducedMotionActive = nextReducedMotion;
    _syncControllerConfiguration();
  }

  @override
  void didUpdateWidget(covariant CatalogueAmbientTrailerHostWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trailer != widget.trailer ||
        oldWidget.isTrailersCapabilityEnabled !=
            widget.isTrailersCapabilityEnabled ||
        oldWidget.isAutoplayEnabled != widget.isAutoplayEnabled) {
      _syncControllerConfiguration();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    unawaited(_controller?.setAppResumed(state == AppLifecycleState.resumed));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_stateSubscription?.cancel());
    _stateSubscription = null;
    unawaited(_controller?.dispose());
    _controller = null;
    super.dispose();
  }

  void _syncControllerConfiguration() {
    final AmbientTrailerPlaybackController? controller = _controller;
    if (controller == null) {
      return;
    }
    unawaited(
      controller.configure(
        trailer: widget.trailer,
        isTrailersCapabilityEnabled: widget.isTrailersCapabilityEnabled,
        isAutoplayEnabled: widget.isAutoplayEnabled,
        isReducedMotionActive: _isReducedMotionActive,
      ),
    );
  }

  Future<void> _pauseForExternalNavigation() async {
    await _controller?.pauseForExternalFocus();
  }

  Future<void> _resumeAfterExternalNavigation() async {
    await _controller?.resumeAfterExternalFocus();
  }

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);
    final CatalogueAmbientTrailerDependencies dependencies = ref.watch(
      catalogueAmbientTrailerDependenciesProvider,
    );
    final OpenfinPlayerEngine? activeEngine = _controller?.activeEngine;
    final Widget? videoSurfaceWidget =
        activeEngine != null && dependencies.videoSurfaceBuilder != null
        ? dependencies.videoSurfaceBuilder!(context, activeEngine)
        : null;

    final MediaDetailAmbientHeaderData? ambientHeaderData =
        widget.trailer != null && widget.isTrailersCapabilityEnabled
        ? MediaDetailAmbientHeaderData(
            ambientVideoWidget: videoSurfaceWidget,
            isVideoVisible: _ambientState.shouldShowVideo,
            isMuted: _ambientState.isMuted,
            showMuteToggle: _ambientState.shouldShowMuteToggle,
            muteTooltip: localizations.catalogueDetailTooltipMuteTrailer,
            unmuteTooltip: localizations.catalogueDetailTooltipUnmuteTrailer,
            onToggleMute: () => unawaited(_controller?.toggleMute()),
            onHeaderVisibilityChanged: (bool isVisible) =>
                unawaited(_controller?.setHeaderVisible(isVisible)),
          )
        : null;

    return widget.builder(
      context,
      ambientHeaderData,
      _pauseForExternalNavigation,
      _resumeAfterExternalNavigation,
    );
  }
}
