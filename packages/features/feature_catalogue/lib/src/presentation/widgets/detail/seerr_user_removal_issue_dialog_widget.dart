import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Elevated Glass confirmation dialog for standard Seerr users filing a
/// pre-filled *"Removal request"* issue with an optional note.
final class SeerrUserRemovalIssueDialogWidget extends StatefulWidget {
  /// Creates a [SeerrUserRemovalIssueDialogWidget].
  const SeerrUserRemovalIssueDialogWidget({required this.title, super.key});

  /// Display title of the media for which removal is requested.
  final String title;

  /// Displays the dialog and resolves to the formatted issue message string
  /// when submitted, or `null` when cancelled.
  static Future<String?> show({
    required BuildContext context,
    required String title,
  }) {
    return showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return SeerrUserRemovalIssueDialogWidget(title: title);
      },
    );
  }

  @override
  State<SeerrUserRemovalIssueDialogWidget> createState() =>
      _SeerrUserRemovalIssueDialogWidgetState();
}

final class _SeerrUserRemovalIssueDialogWidgetState
    extends State<SeerrUserRemovalIssueDialogWidget> {
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _noteController = TextEditingController();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _handleSubmit(FeatureCatalogueLocalizations localizations) {
    final String trimmedNote = _noteController.text.trim();
    final String prefix = localizations.catalogueDetailUserRemovalIssuePrefix;
    final String formattedMessage = trimmedNote.isEmpty
        ? '$prefix: ${widget.title}'
        : '$prefix: ${widget.title} — $trimmedNote';
    Navigator.of(context).pop(formattedMessage);
  }

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return GlassModalDialogWidget(
      title: localizations.catalogueDetailUserRemovalTitle(widget.title),
      closeTooltip: localizations.catalogueDetailCloseTooltip,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            localizations.catalogueDetailUserRemovalMessage,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.medium),
          GlassTextFieldWidget(
            label: localizations.catalogueDetailUserRemovalIssuePrefix,
            hintText: localizations.catalogueDetailUserRemovalNoteHint,
            controller: _noteController,
            prefixIcon: Icons.comment_outlined,
          ),
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          GlassActionButtonWidget(
            label: localizations.catalogueDetailRequestCancel,
            variant: GlassButtonVariant.secondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
          const SizedBox(width: OpenfinSpacing.small),
          GlassActionButtonWidget(
            label: localizations.catalogueDetailUserRemovalSubmit,
            onPressed: () => _handleSubmit(localizations),
          ),
        ],
      ),
    );
  }
}
