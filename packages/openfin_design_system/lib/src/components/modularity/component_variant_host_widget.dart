import 'package:material_ui/material_ui.dart';

import 'module_error_boundary_widget.dart';

/// Pure-UI isolation host wrapping an injected UI component variant inside
/// [ModuleErrorBoundaryWidget].
///
/// ### Recovery & Hot-Swap Behavior
/// - Keys the inner [ModuleErrorBoundaryWidget] on `slotId + variantId` so
///   switching variants live immediately mounts the new variant subtree and
///   clears any error state from a previously crashing variant.
/// - When a **non-default** variant throws during build (`!isDefaultVariant`),
///   wires [resetToDefaultLabel] and [onResetToDefaultPressed] into the
///   boundary's secondary recovery action so the user can revert to the slot's
///   default variant in one tap.
/// - When the **default** variant itself throws (`isDefaultVariant == true`),
///   omits the redundant Reset to Default action and exposes only **Retry**.
final class ComponentVariantHostWidget extends StatelessWidget {
  /// Creates a [ComponentVariantHostWidget].
  const ComponentVariantHostWidget({
    required this.slotId,
    required this.variantId,
    required this.componentDisplayName,
    required this.isDefaultVariant,
    required this.fallbackTitle,
    required this.fallbackMessage,
    required this.retryLabel,
    required this.builder,
    this.resetToDefaultLabel,
    this.onResetToDefaultPressed,
    this.onError,
    super.key,
  });

  /// Machine-readable identifier of the component slot (e.g., `media.carousel`).
  final String slotId;

  /// Machine-readable identifier of the currently active variant (e.g.,
  /// `carousel.spotlight_backdrop`).
  final String variantId;

  /// Localized display name of the component or active variant shown in the
  /// fallback badge if a rendering crash occurs.
  final String componentDisplayName;

  /// Whether [variantId] is the slot's canonical default fallback variant.
  ///
  /// Controls whether the one-tap **Reset to Default Variant** recovery button
  /// is offered on error.
  final bool isDefaultVariant;

  /// Localized heading shown when [builder] throws an exception.
  final String fallbackTitle;

  /// Localized explanation shown beneath [fallbackTitle].
  final String fallbackMessage;

  /// Localized label for the **Retry** recovery action.
  final String retryLabel;

  /// Optional localized label for the **Reset to Default Variant** recovery
  /// action shown only when [isDefaultVariant] is `false`.
  final String? resetToDefaultLabel;

  /// Optional callback invoked when the user taps **Reset to Default Variant**.
  final VoidCallback? onResetToDefaultPressed;

  /// Builder producing the active variant widget tree.
  final WidgetBuilder builder;

  /// Optional error observer forwarded to [ModuleErrorBoundaryWidget].
  final void Function(String moduleId, Object error, StackTrace stackTrace)?
  onError;

  @override
  Widget build(BuildContext context) {
    final bool shouldOfferResetToDefault =
        !isDefaultVariant &&
        resetToDefaultLabel != null &&
        onResetToDefaultPressed != null;

    return ModuleErrorBoundaryWidget(
      key: ValueKey<String>('component_variant_host_${slotId}_$variantId'),
      moduleId: '$slotId:$variantId',
      moduleName: componentDisplayName,
      fallbackTitle: fallbackTitle,
      fallbackMessage: fallbackMessage,
      retryLabel: retryLabel,
      secondaryActionLabel: shouldOfferResetToDefault
          ? resetToDefaultLabel
          : null,
      onSecondaryActionPressed: shouldOfferResetToDefault
          ? onResetToDefaultPressed
          : null,
      onError: onError,
      builder: builder,
    );
  }
}
