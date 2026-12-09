import 'package:material_ui/material_ui.dart';

import '../../layout/glass_detail_pane_header_widget.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';

/// Reusable elevated Glass modal dialog shell with a header + Close button,
/// scrollable body, and optional pinned footer actions.
///
/// Uses `GlassSurfaceLevel.elevated` as a persistent modal chrome layer while
/// keeping all inner controls zero-blur.
final class GlassModalDialogWidget extends StatelessWidget {
  /// Creates a [GlassModalDialogWidget].
  const GlassModalDialogWidget({
    required this.title,
    required this.closeTooltip,
    required this.body,
    this.footer,
    this.onClose,
    this.maxWidth = defaultMaxWidth,
    this.maxHeightFactor = defaultMaxHeightFactor,
    super.key,
  });

  /// Default maximum dialog width (`560dp`) keeping forms comfortable on
  /// tablets and desktop viewports.
  static const double defaultMaxWidth = 560.0;

  /// Default maximum viewport height ratio (`85%`) before scrolling [body].
  static const double defaultMaxHeightFactor = 0.85;

  /// Localized dialog heading displayed in the header bar.
  final String title;

  /// Localized accessibility tooltip for the top-right Close button.
  final String closeTooltip;

  /// Primary scrollable dialog content.
  final Widget body;

  /// Optional pinned footer action row rendered beneath [body].
  final Widget? footer;

  /// Optional custom close handler; defaults to `Navigator.of(context).pop()`.
  final VoidCallback? onClose;

  /// Maximum horizontal width of the modal dialog.
  final double maxWidth;

  /// Maximum vertical fraction of the viewport height occupied by the dialog.
  final double maxHeightFactor;

  @override
  Widget build(BuildContext context) {
    final Size viewportSize = MediaQuery.sizeOf(context);

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.all(OpenfinSpacing.medium),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: maxWidth,
          maxHeight: viewportSize.height * maxHeightFactor,
        ),
        child: GlassSurfaceWidget(
          level: GlassSurfaceLevel.elevated,
          borderRadius: OpenfinRadius.extraLarge,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              GlassDetailPaneHeaderWidget(
                title: title,
                closeTooltip: closeTooltip,
                onClose: onClose ?? () => Navigator.of(context).pop(),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(
                    OpenfinSpacing.large,
                    OpenfinSpacing.extraSmall,
                    OpenfinSpacing.large,
                    OpenfinSpacing.medium,
                  ),
                  child: body,
                ),
              ),
              if (footer != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    OpenfinSpacing.large,
                    OpenfinSpacing.extraSmall,
                    OpenfinSpacing.large,
                    OpenfinSpacing.large,
                  ),
                  child: footer,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
