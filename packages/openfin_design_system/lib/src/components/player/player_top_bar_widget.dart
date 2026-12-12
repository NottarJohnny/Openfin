import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import 'player_round_icon_button_widget.dart';

/// Top bar of the Liquid Glass video player HUD hosting the Back/Close round
/// button, formatted media title (`SxxExx — Episode Title` or movie title),
/// Control Lock button, and optional platform-gated Picture-in-Picture button.
final class PlayerTopBarWidget extends StatelessWidget {
  /// Creates a [PlayerTopBarWidget].
  const PlayerTopBarWidget({
    required this.title,
    required this.backTooltip,
    required this.lockTooltip,
    required this.pipTooltip,
    required this.isPipSupported,
    required this.onBack,
    required this.onLock,
    this.onEnterPip,
    super.key,
  });

  /// Formatted media title displayed across the center of the top bar.
  final String title;

  /// Localized tooltip for the Back/Close button.
  final String backTooltip;

  /// Localized tooltip for the Control Lock button.
  final String lockTooltip;

  /// Localized tooltip for the Picture-in-Picture button.
  final String pipTooltip;

  /// Whether the Picture-in-Picture round button should be rendered.
  final bool isPipSupported;

  /// Invoked when the user taps Back/Close.
  final VoidCallback onBack;

  /// Invoked when the user taps Control Lock.
  final VoidCallback onLock;

  /// Optional callback invoked when the user taps Picture-in-Picture.
  final VoidCallback? onEnterPip;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return Row(
      children: <Widget>[
        PlayerRoundIconButtonWidget(
          icon: Icons.arrow_back_rounded,
          tooltip: backTooltip,
          onPressed: onBack,
        ),
        const SizedBox(width: OpenfinSpacing.small),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleMedium?.copyWith(
              color: colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(width: OpenfinSpacing.small),
        if (isPipSupported && onEnterPip != null) ...<Widget>[
          PlayerRoundIconButtonWidget(
            icon: Icons.picture_in_picture_alt_rounded,
            tooltip: pipTooltip,
            onPressed: onEnterPip,
          ),
          const SizedBox(width: OpenfinSpacing.extraSmall),
        ],
        PlayerRoundIconButtonWidget(
          icon: Icons.lock_outline_rounded,
          tooltip: lockTooltip,
          onPressed: onLock,
        ),
      ],
    );
  }
}
