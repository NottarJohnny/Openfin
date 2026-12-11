import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_catalogue_localizations.dart';

/// Elevated Glass confirmation dialog for Admin / Manage Requests users
/// directly deleting a media record from Seerr, with an optional toggle to
/// also delete files from Radarr / Sonarr.
final class SeerrAdminRemoveMediaDialogWidget extends StatefulWidget {
  /// Creates a [SeerrAdminRemoveMediaDialogWidget].
  const SeerrAdminRemoveMediaDialogWidget({required this.title, super.key});

  /// Display title of the media being removed.
  final String title;

  /// Displays the dialog and resolves to `({bool confirmed, bool deleteFiles})`.
  static Future<({bool confirmed, bool deleteFiles})> show({
    required BuildContext context,
    required String title,
  }) async {
    final ({bool confirmed, bool deleteFiles})? result =
        await showDialog<({bool confirmed, bool deleteFiles})>(
          context: context,
          builder: (BuildContext dialogContext) {
            return SeerrAdminRemoveMediaDialogWidget(title: title);
          },
        );
    return result ?? (confirmed: false, deleteFiles: false);
  }

  @override
  State<SeerrAdminRemoveMediaDialogWidget> createState() =>
      _SeerrAdminRemoveMediaDialogWidgetState();
}

final class _SeerrAdminRemoveMediaDialogWidgetState
    extends State<SeerrAdminRemoveMediaDialogWidget> {
  bool _deleteFiles = false;

  @override
  Widget build(BuildContext context) {
    final FeatureCatalogueLocalizations localizations =
        FeatureCatalogueLocalizations.of(context);
    final TextTheme textTheme = Theme.of(context).textTheme;
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return GlassModalDialogWidget(
      title: localizations.catalogueDetailAdminRemoveTitle(widget.title),
      closeTooltip: localizations.catalogueDetailCloseTooltip,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            localizations.catalogueDetailAdminRemoveMessage,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.medium),
          GlassSwitchTileWidget(
            title: localizations.catalogueDetailAdminRemoveDeleteFilesToggle,
            icon: Icons.delete_sweep_outlined,
            value: _deleteFiles,
            onChanged: (bool nextValue) {
              setState(() {
                _deleteFiles = nextValue;
              });
            },
          ),
        ],
      ),
      footer: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: <Widget>[
          GlassActionButtonWidget(
            label: localizations.catalogueDetailRequestCancel,
            variant: GlassButtonVariant.secondary,
            onPressed: () => Navigator.of(
              context,
            ).pop((confirmed: false, deleteFiles: false)),
          ),
          const SizedBox(width: OpenfinSpacing.small),
          GlassActionButtonWidget(
            label: localizations.catalogueDetailAdminRemoveConfirm,
            onPressed: () => Navigator.of(
              context,
            ).pop((confirmed: true, deleteFiles: _deleteFiles)),
          ),
        ],
      ),
    );
  }
}
