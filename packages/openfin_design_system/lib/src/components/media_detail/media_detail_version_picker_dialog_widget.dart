import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import '../controls/glass_selectable_list_tile_widget.dart';
import '../feedback/glass_modal_dialog_widget.dart';
import 'media_detail_version_option_data.dart';
import 'media_detail_version_selector_data.dart';

/// Reusable elevated Glass modal dialog presenting all physical media versions
/// for a movie or episode using [GlassModalDialogWidget] and zero-blur
/// [GlassSelectableListTileWidget] rows.
final class MediaDetailVersionPickerDialogWidget extends StatelessWidget {
  /// Creates a [MediaDetailVersionPickerDialogWidget].
  const MediaDetailVersionPickerDialogWidget({
    required this.selector,
    super.key,
  });

  /// Compact maximum modal width (`460dp`) tailored to version option rows.
  static const double _dialogMaxWidth = 460.0;

  /// Pure-UI version selector contract providing options and callbacks.
  final MediaDetailVersionSelectorData selector;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final MediaDetailVersionOptionData? activeOption = selector.selectedOption;

    return GlassModalDialogWidget(
      title: selector.pickerTitle,
      closeTooltip: selector.closeTooltip,
      maxWidth: _dialogMaxWidth,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          for (
            int optionIndex = 0;
            optionIndex < selector.options.length;
            optionIndex += 1
          ) ...<Widget>[
            if (optionIndex > 0) const SizedBox(height: OpenfinSpacing.small),
            GlassSelectableListTileWidget(
              title: selector.options[optionIndex].label,
              subtitle: selector.options[optionIndex].subtitle,
              icon: Icons.layers_outlined,
              isSelected: activeOption?.id == selector.options[optionIndex].id,
              showChevron: false,
              trailing: activeOption?.id == selector.options[optionIndex].id
                  ? Icon(
                      Icons.check_rounded,
                      size: OpenfinSpacing.standardIconSize,
                      color: colorScheme.primary,
                    )
                  : null,
              onTap: () {
                final String chosenId = selector.options[optionIndex].id;
                Navigator.of(context).pop();
                selector.onSelected(chosenId);
              },
            ),
          ],
        ],
      ),
    );
  }
}
