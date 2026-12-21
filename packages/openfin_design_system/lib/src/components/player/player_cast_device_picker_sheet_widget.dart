import 'package:material_ui/material_ui.dart';

import '../../tokens/glass_button_variant.dart';
import '../../tokens/glass_status_tone.dart';
import '../../tokens/glass_surface_level.dart';
import '../../tokens/openfin_spacing.dart';
import '../controls/glass_action_button_widget.dart';
import '../feedback/glass_compact_notice_strip_widget.dart';
import '../feedback/glass_status_badge_widget.dart';
import '../surfaces/glass_surface_widget.dart';
import 'player_cast_connected_controls_widget.dart';
import 'player_cast_device_item_data.dart';
import 'player_cast_device_tile_widget.dart';
import 'player_round_icon_button_widget.dart';

/// Elevated Liquid Glass modal sheet presenting discovered Cast receivers,
/// optional native iOS AirPlay route picker trigger, scanning feedback, empty
/// recovery state with **Rescan**, and connected remote volume/disconnect
/// controls.
///
/// Uses a single `GlassSurfaceWidget(level: GlassSurfaceLevel.elevated)` layer
/// (`<= 2` blur budget) and automatically falls back to a high-contrast opaque
/// surface under Reduced Transparency.
final class PlayerCastDevicePickerSheetWidget extends StatelessWidget {
  /// Creates a [PlayerCastDevicePickerSheetWidget].
  const PlayerCastDevicePickerSheetWidget({
    required this.title,
    required this.closeTooltip,
    required this.scanningLabel,
    required this.emptyTitle,
    required this.emptyMessage,
    required this.rescanButtonLabel,
    required this.connectedBadgeLabel,
    required this.connectingBadgeLabel,
    required this.volumeLabel,
    required this.disconnectButtonLabel,
    required this.devices,
    required this.isScanning,
    required this.volume,
    required this.onSelectDevice,
    required this.onRescan,
    required this.onVolumeChanged,
    required this.onDisconnect,
    required this.onClose,
    this.connectedDeviceName,
    this.showAirPlayAction = false,
    this.airPlayButtonLabel,
    this.onOpenAirPlayPicker,
    this.vpnRelayBadgeLabel,
    this.infoBannerMessage,
    super.key,
  });

  /// Scrim backdrop alpha dimming the player canvas behind the modal sheet.
  static const double _backdropScrimAlpha = 0.56;

  /// Maximum modal card width on tablets and landscape phones (`420dp`).
  static const double _maxSheetWidth = 420.0;

  /// Maximum modal card height fraction relative to viewport height.
  static const double _maxSheetHeightFactor = 0.82;

  /// Compact scanning indicator diameter displayed in the header.
  static const double _scanningSpinnerSize = 14.0;

  /// Compact scanning indicator stroke width.
  static const double _scanningSpinnerStrokeWidth = 2.0;

  /// Empty-state receiver icon size (`40dp`) centered above the guidance text.
  static const double _emptyStateIconSize = 40.0;

  /// Localized modal header title (for example `"Cast to device"`).
  final String title;

  /// Localized tooltip for the close icon button.
  final String closeTooltip;

  /// Localized live scanning indicator label.
  final String scanningLabel;

  /// Localized empty state headline when zero receivers are found.
  final String emptyTitle;

  /// Localized empty state guidance (including Local Network permission tips).
  final String emptyMessage;

  /// Localized label for the **Rescan** recovery button.
  final String rescanButtonLabel;

  /// Localized badge label for the connected device tile and header.
  final String connectedBadgeLabel;

  /// Localized badge label for a device currently connecting.
  final String connectingBadgeLabel;

  /// Localized label for the remote volume slider.
  final String volumeLabel;

  /// Localized label for the **Stop Casting** disconnect button.
  final String disconnectButtonLabel;

  /// Discovered Cast receiver rows.
  final List<PlayerCastDeviceItemData> devices;

  /// Whether network discovery is currently scanning.
  final bool isScanning;

  /// Current normalized remote receiver volume (`0.0`–`1.0`).
  final double volume;

  /// Optional name of the currently connected receiver; shows connected
  /// volume/disconnect controls when non-null.
  final String? connectedDeviceName;

  /// Whether to render the iOS native AirPlay route picker button.
  final bool showAirPlayAction;

  /// Localized label for the iOS AirPlay button.
  final String? airPlayButtonLabel;

  /// Callback invoked when a receiver row is tapped.
  final ValueChanged<String> onSelectDevice;

  /// Callback invoked when the user taps **Rescan**.
  final VoidCallback onRescan;

  /// Callback invoked when the user drags the remote volume slider.
  final ValueChanged<double> onVolumeChanged;

  /// Callback invoked when the user taps **Stop Casting**.
  final VoidCallback onDisconnect;

  /// Optional callback invoked when the user taps the iOS AirPlay button.
  final VoidCallback? onOpenAirPlayPicker;

  /// Optional localized badge label indicating WireGuard VPN LAN relay mode
  /// (for example `"Relaying via VPN"`). Rendered with zero added blur.
  final String? vpnRelayBadgeLabel;

  /// Optional localized non-blocking informational banner shown inside the
  /// sheet (for example iOS foreground-stay guidance during VPN casting).
  /// Rendered with zero added blur.
  final String? infoBannerMessage;

  /// Callback invoked when the user dismisses the modal sheet.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextTheme textTheme = theme.textTheme;
    final double maxHeight =
        MediaQuery.sizeOf(context).height * _maxSheetHeightFactor;

    return Stack(
      children: <Widget>[
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onClose,
            child: ColoredBox(
              color: Colors.black.withValues(alpha: _backdropScrimAlpha),
            ),
          ),
        ),
        Center(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(OpenfinSpacing.medium),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: _maxSheetWidth,
                  maxHeight: maxHeight,
                ),
                child: GlassSurfaceWidget(
                  level: GlassSurfaceLevel.elevated,
                  padding: const EdgeInsets.all(OpenfinSpacing.medium),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  Text(
                                    title,
                                    style: textTheme.titleMedium?.copyWith(
                                      color: colorScheme.onSurface,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (vpnRelayBadgeLabel != null) ...<Widget>[
                                    const SizedBox(
                                      height: OpenfinSpacing.extraSmall,
                                    ),
                                    GlassStatusBadgeWidget(
                                      label: vpnRelayBadgeLabel!,
                                      tone: GlassStatusTone.info,
                                      icon: Icons.vpn_lock_rounded,
                                    ),
                                  ],
                                  if (isScanning) ...<Widget>[
                                    const SizedBox(
                                      height: OpenfinSpacing.extraSmall,
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        SizedBox(
                                          width: _scanningSpinnerSize,
                                          height: _scanningSpinnerSize,
                                          child: CircularProgressIndicator(
                                            strokeWidth:
                                                _scanningSpinnerStrokeWidth,
                                            color: colorScheme.primary,
                                          ),
                                        ),
                                        const SizedBox(
                                          width: OpenfinSpacing.extraSmall,
                                        ),
                                        Text(
                                          scanningLabel,
                                          style: textTheme.labelSmall?.copyWith(
                                            color: colorScheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            PlayerRoundIconButtonWidget(
                              icon: Icons.close_rounded,
                              tooltip: closeTooltip,
                              onPressed: onClose,
                            ),
                          ],
                        ),
                        if (infoBannerMessage != null) ...<Widget>[
                          const SizedBox(height: OpenfinSpacing.small),
                          GlassCompactNoticeStripWidget(
                            message: infoBannerMessage!,
                          ),
                        ],
                        if (connectedDeviceName != null) ...<Widget>[
                          const SizedBox(height: OpenfinSpacing.medium),
                          PlayerCastConnectedControlsWidget(
                            connectedDeviceName: connectedDeviceName!,
                            connectedHeaderLabel: connectedBadgeLabel,
                            volumeLabel: volumeLabel,
                            disconnectButtonLabel: disconnectButtonLabel,
                            volume: volume,
                            onVolumeChanged: onVolumeChanged,
                            onDisconnect: onDisconnect,
                          ),
                        ],
                        if (showAirPlayAction &&
                            airPlayButtonLabel != null &&
                            onOpenAirPlayPicker != null) ...<Widget>[
                          const SizedBox(height: OpenfinSpacing.medium),
                          GlassActionButtonWidget(
                            label: airPlayButtonLabel!,
                            icon: Icons.airplay_rounded,
                            variant: GlassButtonVariant.secondary,
                            isExpanded: true,
                            onPressed: onOpenAirPlayPicker,
                          ),
                        ],
                        const SizedBox(height: OpenfinSpacing.medium),
                        if (devices.isNotEmpty)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              for (
                                var index = 0;
                                index < devices.length;
                                index++
                              ) ...<Widget>[
                                if (index > 0)
                                  const SizedBox(height: OpenfinSpacing.small),
                                PlayerCastDeviceTileWidget(
                                  device: devices[index],
                                  connectedBadgeLabel: connectedBadgeLabel,
                                  connectingBadgeLabel: connectingBadgeLabel,
                                  onTap: () =>
                                      onSelectDevice(devices[index].id),
                                ),
                              ],
                            ],
                          )
                        else if (connectedDeviceName == null)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Icon(
                                Icons.cast_rounded,
                                size: _emptyStateIconSize,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(height: OpenfinSpacing.small),
                              Text(
                                emptyTitle,
                                textAlign: TextAlign.center,
                                style: textTheme.titleSmall?.copyWith(
                                  color: colorScheme.onSurface,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: OpenfinSpacing.extraSmall),
                              Text(
                                emptyMessage,
                                textAlign: TextAlign.center,
                                style: textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: OpenfinSpacing.medium),
                              GlassActionButtonWidget(
                                label: rescanButtonLabel,
                                icon: Icons.refresh_rounded,
                                variant: GlassButtonVariant.secondary,
                                onPressed: onRescan,
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
