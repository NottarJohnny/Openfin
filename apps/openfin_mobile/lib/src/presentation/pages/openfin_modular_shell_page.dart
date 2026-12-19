import 'package:feature_settings/feature_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../module/mobile_dock_icon_resolver.dart';
import '../../module/mobile_module_registry_provider.dart';
import '../providers/ambient_trailer_focus_coordinator_provider.dart';
import '../widgets/shell_error_banner_widget.dart';

/// Root composition shell hosting Openfin's `GlassAmbientBackdropWidget`,
/// active routed module [child], non-blocking [ShellErrorBannerWidget], and the
/// 100% dynamic [FloatingGlassDockWidget] driven from `ModuleRegistry` and
/// `featureFlagsProvider`.
///
/// ### GPU Blur Budget
/// - `Layer 0`: [GlassAmbientBackdropWidget] (0 blur)
/// - `Layer 1`: Active module's `AdaptiveMasterDetailScaffold` or
///   `GlassSinglePaneScaffold` panes (extending full-bleed behind the dock)
/// - `Layer 2`: [FloatingGlassDockWidget] (`GlassSurfaceLevel.dock`)
final class OpenfinModularShellPage extends ConsumerWidget {
  /// Creates an [OpenfinModularShellPage].
  const OpenfinModularShellPage({
    required this.currentLocation,
    required this.child,
    super.key,
  });

  /// Active GoRouter location path used to highlight the matching dock item.
  final String currentLocation;

  /// Active Level-1 module subtree supplied by `GoRouter`'s `ShellRoute`.
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);
    final ModuleRegistry moduleRegistry = ref.watch(
      mobileModuleRegistryProvider,
    );
    // WHY: Selecting strictly Level-1 dock module flag states (as a value-equal
    // signature) ensures toggling Level-2 section or capability flags in
    // Settings never rebuilds the entire modular shell and Floating Glass Dock.
    final List<OpenfinModuleDescriptor> registeredModules =
        moduleRegistry.registeredModules;
    ref.watch(
      featureFlagsProvider.select((FeatureFlagsViewState flagsState) {
        final StringBuffer signatureBuffer = StringBuffer();
        for (final OpenfinModuleDescriptor module in registeredModules) {
          signatureBuffer
            ..write(module.featureFlagId)
            ..write('=')
            ..write(flagsState.isEffectiveEnabled(module.featureFlagId) ? 1 : 0)
            ..write(';');
        }
        return signatureBuffer.toString();
      }),
    );

    final Map<String, bool> effectiveFlagsMap = ref
        .read(featureFlagsProvider)
        .effectiveFlagsMap;
    final List<OpenfinModuleDescriptor> activeDockModules = moduleRegistry
        .resolveActiveDockModules(effectiveFlags: effectiveFlagsMap);

    final List<GlassDockDestination> dockDestinations = <GlassDockDestination>[
      for (final OpenfinModuleDescriptor module in activeDockModules)
        MobileDockIconResolver.resolveDestination(
          module: module,
          localizations: localizations,
        ),
    ];

    final OpenfinModuleDescriptor? matchedModule = moduleRegistry
        .findModuleForRouteLocation(currentLocation);
    final int matchedIndex = matchedModule == null
        ? 0
        : activeDockModules.indexWhere(
            (OpenfinModuleDescriptor module) => module.id == matchedModule.id,
          );
    final int selectedIndex = matchedIndex >= 0 ? matchedIndex : 0;
    final double dockBottomInset = FloatingGlassDockWidget.totalReservedHeight(
      context,
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: GlassAmbientBackdropWidget(
        child: GlassDockInsetScope(
          bottomInset: dockBottomInset,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              Positioned.fill(child: child),
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ShellErrorBannerWidget(),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: RepaintBoundary(
                  child: FloatingGlassDockWidget(
                    destinations: dockDestinations,
                    selectedIndex: selectedIndex,
                    onDestinationSelected: (int tappedIndex) {
                      if (tappedIndex < 0 ||
                          tappedIndex >= activeDockModules.length) {
                        return;
                      }
                      final OpenfinModuleDescriptor targetModule =
                          activeDockModules[tappedIndex];
                      if (tappedIndex != selectedIndex) {
                        ref
                            .read(ambientTrailerFocusCoordinatorProvider)
                            .notifyFocusLost();
                      }
                      context.go(targetModule.routePath);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
