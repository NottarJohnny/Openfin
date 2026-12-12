import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_radius.dart';
import '../../tokens/openfin_spacing.dart';
import '../surfaces/glass_surface_widget.dart';
import 'player_round_icon_button_widget.dart';

/// Minimal Control Lock overlay intercepting all screen taps while locked and
/// briefly revealing only the round Unlock button (with a compact status pill)
/// when tapped.
final class PlayerLockedOverlayWidget extends StatelessWidget {
  /// Creates a [PlayerLockedOverlayWidget].
  const PlayerLockedOverlayWidget({
    required this.isUnlockHintVisible,
    required this.unlockTooltip,
    required this.lockedMessage,
    required this.onTapScreen,
    required this.onUnlock,
    super.key,
  });

  /// Whether the temporary Unlock button is currently visible.
  final bool isUnlockHintVisible;

  /// Localized tooltip for the round Unlock button.
  final String unlockTooltip;

  /// Localized brief message confirming controls are locked.
  final String lockedMessage;

  /// Invoked when the user taps anywhere on the locked screen to briefly show
  /// the Unlock button.
  final VoidCallback onTapScreen;

  /// Invoked when the user taps the round Unlock button.
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTapScreen,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(OpenfinSpacing.medium),
          child: Align(
            alignment: Alignment.topRight,
            child: isUnlockHintVisible
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      GlassSurfaceWidget(
                        level: GlassSurfaceLevel.elevated,
                        borderRadius: OpenfinRadius.pill,
                        padding: const EdgeInsets.symmetric(
                          horizontal: OpenfinSpacing.small,
                          vertical: OpenfinSpacing.extraSmall,
                        ),
                        child: Text(
                          lockedMessage,
                          style: textTheme.labelMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: OpenfinSpacing.extraSmall),
                      PlayerRoundIconButtonWidget(
                        icon: Icons.lock_open_rounded,
                        tooltip: unlockTooltip,
                        isActive: true,
                        onPressed: onUnlock,
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}
