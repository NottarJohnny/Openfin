import 'package:material_ui/material_ui.dart';
import 'package:playfin_core/playfin_core.dart';

import '../../l10n/generated/playfin_mobile_localizations.dart';
import '../../theme/playfin_mobile_spacing.dart';

/// Card presenting a Material 3 [SegmentedButton] for live switching between
/// **System**, **Light**, and **Dark** theme modes.
final class ThemeModeSelectorCardWidget extends StatelessWidget {
  /// Creates a [ThemeModeSelectorCardWidget].
  const ThemeModeSelectorCardWidget({
    required this.selectedThemeMode,
    required this.onThemeModeSelected,
    super.key,
  });

  /// Currently active [PlayfinThemeMode].
  final PlayfinThemeMode selectedThemeMode;

  /// Callback invoked whenever the user selects a new [PlayfinThemeMode].
  final ValueChanged<PlayfinThemeMode> onThemeModeSelected;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final PlayfinMobileLocalizations localizations =
        PlayfinMobileLocalizations.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(PlayfinMobileSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              localizations.themeModeSectionTitle,
              style: themeData.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: PlayfinMobileSpacing.medium),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<PlayfinThemeMode>(
                showSelectedIcon: false,
                segments: <ButtonSegment<PlayfinThemeMode>>[
                  ButtonSegment<PlayfinThemeMode>(
                    value: PlayfinThemeMode.system,
                    icon: const Icon(Icons.brightness_auto_outlined),
                    label: Text(
                      localizations.themeModeSystem,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<PlayfinThemeMode>(
                    value: PlayfinThemeMode.light,
                    icon: const Icon(Icons.light_mode_outlined),
                    label: Text(
                      localizations.themeModeLight,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<PlayfinThemeMode>(
                    value: PlayfinThemeMode.dark,
                    icon: const Icon(Icons.dark_mode_outlined),
                    label: Text(
                      localizations.themeModeDark,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: <PlayfinThemeMode>{selectedThemeMode},
                onSelectionChanged: (Set<PlayfinThemeMode> updatedSelection) {
                  if (updatedSelection.isNotEmpty) {
                    onThemeModeSelected(updatedSelection.first);
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
