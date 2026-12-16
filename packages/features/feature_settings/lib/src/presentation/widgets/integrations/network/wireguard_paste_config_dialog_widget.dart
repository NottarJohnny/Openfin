import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../../l10n/generated/feature_settings_localizations.dart';
import '../../../../l10n/settings_error_message_resolver.dart';

/// Callback signature invoked when [WireguardPasteConfigDialogWidget] submits
/// a pasted `.conf` configuration buffer.
typedef SubmitPastedWireguardConfigCallback =
    Future<({bool didSucceed, OpenfinError? error})> Function({
      required String rawConfigText,
      String? suggestedProfileName,
    });

/// Elevated Glass dialog accepting a pasted `wg-quick` `.conf` text buffer,
/// providing a one-tap **Paste from Clipboard** helper, inline localized error
/// feedback, and immediate controller memory wiping upon close.
final class WireguardPasteConfigDialogWidget extends StatefulWidget {
  /// Creates a [WireguardPasteConfigDialogWidget].
  const WireguardPasteConfigDialogWidget({required this.onSubmit, super.key});

  /// Callback parsing, encrypting, and connecting the pasted configuration.
  final SubmitPastedWireguardConfigCallback onSubmit;

  /// Presents [WireguardPasteConfigDialogWidget] inside a modal route.
  static Future<bool> show({
    required BuildContext context,
    required SubmitPastedWireguardConfigCallback onSubmit,
  }) async {
    final bool? imported = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) =>
          WireguardPasteConfigDialogWidget(onSubmit: onSubmit),
    );
    return imported ?? false;
  }

  @override
  State<WireguardPasteConfigDialogWidget> createState() =>
      _WireguardPasteConfigDialogWidgetState();
}

final class _WireguardPasteConfigDialogWidgetState
    extends State<WireguardPasteConfigDialogWidget> {
  late final TextEditingController _profileNameController;
  late final TextEditingController _configTextController;
  bool _isSubmitting = false;
  String? _validationErrorText;

  @override
  void initState() {
    super.initState();
    _profileNameController = TextEditingController();
    _configTextController = TextEditingController();
  }

  @override
  void dispose() {
    // Wipe any pasted `PrivateKey` / `PresharedKey` lines from controller
    // memory immediately when the dialog closes.
    _configTextController.clear();
    _profileNameController.dispose();
    _configTextController.dispose();
    super.dispose();
  }

  Future<void> _pasteFromClipboard() async {
    if (_isSubmitting) {
      return;
    }
    final ClipboardData? clipboardData = await Clipboard.getData(
      Clipboard.kTextPlain,
    );
    final String? pastedText = clipboardData?.text;
    if (!mounted || pastedText == null || pastedText.trim().isEmpty) {
      return;
    }
    setState(() {
      _configTextController.text = pastedText;
      _validationErrorText = null;
    });
  }

  Future<void> _handleSubmit(FeatureSettingsLocalizations localizations) async {
    if (_isSubmitting) {
      return;
    }

    final String rawConfigText = _configTextController.text;
    if (rawConfigText.trim().isEmpty) {
      setState(() {
        _validationErrorText = localizations.errorWireguardInvalidConfigFormat;
      });
      return;
    }

    setState(() {
      _isSubmitting = true;
      _validationErrorText = null;
    });

    final String trimmedName = _profileNameController.text.trim();
    final ({bool didSucceed, OpenfinError? error}) outcome = await widget
        .onSubmit(
          rawConfigText: rawConfigText,
          suggestedProfileName: trimmedName.isEmpty ? null : trimmedName,
        );
    if (!mounted) {
      return;
    }

    if (outcome.didSucceed) {
      _configTextController.clear();
      Navigator.of(context).pop(true);
      return;
    }

    setState(() {
      _isSubmitting = false;
      _validationErrorText = outcome.error != null
          ? SettingsErrorMessageResolver.resolve(
              localizations: localizations,
              error: outcome.error!,
            )
          : localizations.errorWireguardInvalidConfigFormat;
    });
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    return GlassModalDialogWidget(
      title: localizations.wireguardPasteDialogTitle,
      closeTooltip: localizations.wireguardPasteDialogCloseTooltip,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GlassTextFieldWidget(
            key: const ValueKey<String>('wireguard_paste_profile_name_field'),
            controller: _profileNameController,
            label: localizations.wireguardProfileNameLabel,
            hintText: localizations.wireguardProfileNameHint,
            prefixIcon: Icons.label_outline_rounded,
            textInputAction: TextInputAction.next,
            enabled: !_isSubmitting,
          ),
          const SizedBox(height: OpenfinSpacing.medium),
          Align(
            alignment: Alignment.centerLeft,
            child: GlassActionButtonWidget(
              key: const ValueKey<String>('wireguard_paste_clipboard_button'),
              label: localizations.wireguardPasteFromClipboardAction,
              icon: Icons.content_paste_go_rounded,
              variant: GlassButtonVariant.secondary,
              onPressed: _isSubmitting ? null : _pasteFromClipboard,
            ),
          ),
          const SizedBox(height: OpenfinSpacing.small),
          GlassTextFieldWidget(
            key: const ValueKey<String>('wireguard_paste_config_text_field'),
            controller: _configTextController,
            label: localizations.wireguardSetupPasteTitle,
            hintText: localizations.wireguardPasteDialogHint,
            helperText: localizations.wireguardPasteDialogHelper,
            errorText: _validationErrorText,
            minLines: 6,
            maxLines: 10,
            keyboardType: TextInputType.multiline,
            textInputAction: TextInputAction.newline,
            autocorrect: false,
            enableSuggestions: false,
            enabled: !_isSubmitting,
            onChanged: (_) {
              if (_validationErrorText != null) {
                setState(() => _validationErrorText = null);
              }
            },
          ),
        ],
      ),
      footer: Wrap(
        alignment: WrapAlignment.end,
        spacing: OpenfinSpacing.small,
        runSpacing: OpenfinSpacing.small,
        children: <Widget>[
          GlassActionButtonWidget(
            key: const ValueKey<String>('wireguard_paste_cancel_button'),
            label: localizations.wireguardPasteCancelAction,
            variant: GlassButtonVariant.secondary,
            onPressed: _isSubmitting
                ? null
                : () => Navigator.of(context).pop(false),
          ),
          GlassActionButtonWidget(
            key: const ValueKey<String>('wireguard_paste_submit_button'),
            label: _isSubmitting
                ? localizations.wireguardConnectingVerifyingHandshakeLabel
                : localizations.wireguardPasteImportAction,
            icon: Icons.shield_rounded,
            onPressed: _isSubmitting
                ? null
                : () => _handleSubmit(localizations),
          ),
        ],
      ),
    );
  }
}
