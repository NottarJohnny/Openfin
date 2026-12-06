import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';

import '../../l10n/generated/openfin_mobile_localizations.dart';
import '../../theme/openfin_mobile_spacing.dart';

/// Card presenting a Material 3 [SegmentedButton] for live switching between
/// **System**, **Light**, and **Dark** theme modes.
final class ThemeModeSelectorCardWidget extends StatelessWidget {
  /// Creates a [ThemeModeSelectorCardWidget].
  const ThemeModeSelectorCardWidget({
    required this.selectedThemeMode,
    required this.onThemeModeSelected,
    super.key,
  });

  /// Currently active [OpenfinThemeMode].
  final OpenfinThemeMode selectedThemeMode;

  /// Callback invoked whenever the user selects a new [OpenfinThemeMode].
  final ValueChanged<OpenfinThemeMode> onThemeModeSelected;

  @override
  Widget build(BuildContext context) {
    final ThemeData themeData = Theme.of(context);
    final OpenfinMobileLocalizations localizations =
        OpenfinMobileLocalizations.of(context);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(OpenfinMobileSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              localizations.themeModeSectionTitle,
              style: themeData.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: OpenfinMobileSpacing.medium),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<OpenfinThemeMode>(
                showSelectedIcon: false,
                segments: <ButtonSegment<OpenfinThemeMode>>[
                  ButtonSegment<OpenfinThemeMode>(
                    value: OpenfinThemeMode.system,
                    icon: const Icon(Icons.brightness_auto_outlined),
                    label: Text(
                      localizations.themeModeSystem,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<OpenfinThemeMode>(
                    value: OpenfinThemeMode.light,
                    icon: const Icon(Icons.light_mode_outlined),
                    label: Text(
                      localizations.themeModeLight,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment<OpenfinThemeMode>(
                    value: OpenfinThemeMode.dark,
                    icon: const Icon(Icons.dark_mode_outlined),
                    label: Text(
                      localizations.themeModeDark,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: <OpenfinThemeMode>{selectedThemeMode},
                onSelectionChanged: (Set<OpenfinThemeMode> updatedSelection) {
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
