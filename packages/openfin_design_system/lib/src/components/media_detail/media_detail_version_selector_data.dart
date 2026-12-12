import 'package:material_ui/material_ui.dart';

import 'media_detail_version_option_data.dart';

/// Pure-UI descriptor driving `MediaDetailVersionSelectorWidget` and
/// `MediaDetailVersionPickerDialogWidget` for multi-version movies and
/// episodes.
@immutable
final class MediaDetailVersionSelectorData {
  /// Creates an immutable [MediaDetailVersionSelectorData].
  MediaDetailVersionSelectorData({
    required this.label,
    required this.pickerTitle,
    required this.closeTooltip,
    required this.tooltip,
    required this.selectedOptionId,
    required Iterable<MediaDetailVersionOptionData> options,
    required this.onSelected,
  }) : options = List<MediaDetailVersionOptionData>.unmodifiable(options);

  /// Localized field/prefix label (for example `Version`).
  final String label;

  /// Localized heading displayed inside the version picker modal dialog.
  final String pickerTitle;

  /// Localized accessibility tooltip for the modal Close button.
  final String closeTooltip;

  /// Localized accessibility tooltip for the selector trigger button.
  final String tooltip;

  /// Identifier of the currently selected [MediaDetailVersionOptionData].
  final String selectedOptionId;

  /// Unmodifiable list of selectable media version options.
  final List<MediaDetailVersionOptionData> options;

  /// Callback invoked with the chosen option's [MediaDetailVersionOptionData.id].
  final ValueChanged<String> onSelected;

  /// Resolves the currently active [MediaDetailVersionOptionData], falling back
  /// to the first option when [selectedOptionId] is absent from [options].
  MediaDetailVersionOptionData? get selectedOption {
    if (options.isEmpty) {
      return null;
    }
    for (final MediaDetailVersionOptionData option in options) {
      if (option.id == selectedOptionId) {
        return option;
      }
    }
    return options.first;
  }
}
