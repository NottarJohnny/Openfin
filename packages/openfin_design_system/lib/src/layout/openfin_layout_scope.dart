import 'package:material_ui/material_ui.dart';

import '../tokens/openfin_form_factor.dart';
import 'adaptive_detail_presentation_mode.dart';

/// Inherited UI layout scope publishing the active [OpenfinFormFactor] and
/// default [AdaptiveDetailPresentationMode] for media browsing destinations.
///
/// Wrapped around the root application by each shell (`apps/openfin_mobile`
/// defaults to [OpenfinFormFactor.touch]; `apps/openfin_tv` sets
/// [OpenfinFormFactor.tv] and [AdaptiveDetailPresentationMode.fullscreen]).
final class OpenfinLayoutScope extends InheritedWidget {
  /// Creates an [OpenfinLayoutScope].
  const OpenfinLayoutScope({
    required this.formFactor,
    required super.child,
    this.defaultMediaDetailMode = AdaptiveDetailPresentationMode.adaptive,
    super.key,
  });

  /// Active UI interaction form factor (`touch` or `tv`).
  final OpenfinFormFactor formFactor;

  /// Default presentation mode used by media browse screens when opening a
  /// Media Detail view.
  final AdaptiveDetailPresentationMode defaultMediaDetailMode;

  /// Returns the nearest ancestor [OpenfinLayoutScope], or `null` if none is
  /// mounted.
  static OpenfinLayoutScope? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<OpenfinLayoutScope>();
  }

  /// Resolves the active [OpenfinFormFactor], falling back safely to
  /// [OpenfinFormFactor.touch] when no [OpenfinLayoutScope] is mounted.
  static OpenfinFormFactor formFactorOf(BuildContext context) {
    return maybeOf(context)?.formFactor ?? OpenfinFormFactor.touch;
  }

  /// Resolves the default [AdaptiveDetailPresentationMode] for media detail
  /// screens, falling back to [AdaptiveDetailPresentationMode.adaptive].
  static AdaptiveDetailPresentationMode defaultMediaDetailModeOf(
    BuildContext context,
  ) {
    return maybeOf(context)?.defaultMediaDetailMode ??
        AdaptiveDetailPresentationMode.adaptive;
  }

  @override
  bool updateShouldNotify(covariant OpenfinLayoutScope oldWidget) {
    return oldWidget.formFactor != formFactor ||
        oldWidget.defaultMediaDetailMode != defaultMediaDetailMode;
  }
}
