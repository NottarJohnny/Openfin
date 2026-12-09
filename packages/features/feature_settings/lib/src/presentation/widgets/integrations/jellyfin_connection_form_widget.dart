import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Callback signature submitted when the Jellyfin sign-in form passes local
/// validation.
typedef JellyfinConnectFormSubmitCallback =
    Future<bool> Function({
      required String rawServerUrl,
      required String username,
      required String password,
    });

/// Zero-blur Glass form for first-time Jellyfin sign-in and expired-session
/// reconnection inside Settings → Integrations.
///
/// Pre-fills server URL and username (never password) whenever
/// [initialCredentials] is supplied (for example after `401` session expiry)
/// and clears the transient password field upon successful submission.
final class JellyfinConnectionFormWidget extends StatefulWidget {
  /// Creates a [JellyfinConnectionFormWidget].
  const JellyfinConnectionFormWidget({
    required this.isReconnectMode,
    required this.isSubmitting,
    required this.onSubmit,
    this.initialCredentials,
    this.onDisconnectPressed,
    super.key,
  });

  /// Renders **Reconnect** copy and optional **Disconnect** action when `true`.
  final bool isReconnectMode;

  /// Disables editing and shows progress copy while authentication is active.
  final bool isSubmitting;

  /// Optional existing passwordless credentials used to pre-fill server URL and
  /// username on reconnection.
  final JellyfinSessionCredentials? initialCredentials;

  /// Callback invoked after client-side URL and required-field validation pass.
  final JellyfinConnectFormSubmitCallback onSubmit;

  /// Optional callback allowing the user to clear an expired configuration
  /// instead of reconnecting.
  final VoidCallback? onDisconnectPressed;

  @override
  State<JellyfinConnectionFormWidget> createState() =>
      _JellyfinConnectionFormWidgetState();
}

final class _JellyfinConnectionFormWidgetState
    extends State<JellyfinConnectionFormWidget> {
  late final TextEditingController _serverUrlController;
  late final TextEditingController _usernameController;
  late final TextEditingController _passwordController;

  String? _serverUrlError;
  String? _usernameError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    final JellyfinSessionCredentials? initial = widget.initialCredentials;
    _serverUrlController = TextEditingController(
      text: initial?.serverUrl ?? '',
    );
    _usernameController = TextEditingController(text: initial?.username ?? '');
    _passwordController = TextEditingController();
  }

  @override
  void didUpdateWidget(covariant JellyfinConnectionFormWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final JellyfinSessionCredentials? previous = oldWidget.initialCredentials;
    final JellyfinSessionCredentials? current = widget.initialCredentials;
    if (previous != current && current != null) {
      if (_serverUrlController.text.trim().isEmpty) {
        _serverUrlController.text = current.serverUrl;
      }
      if (_usernameController.text.trim().isEmpty) {
        _usernameController.text = current.username;
      }
    }
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit(FeatureSettingsLocalizations localizations) async {
    if (widget.isSubmitting) {
      return;
    }

    final String rawUrl = _serverUrlController.text;
    final String username = _usernameController.text.trim();
    final String password = _passwordController.text;

    String? nextUrlError;
    if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(rawUrl)) {
      nextUrlError = localizations.errorInsecureHttpUrlRejected;
    } else if (OpenfinServerUrlValidator.tryNormalizeUserInputUrl(rawUrl) ==
        null) {
      nextUrlError = localizations.errorInvalidServerUrl;
    }

    final String? nextUsernameError = username.isEmpty
        ? localizations.jellyfinValidationUsernameRequired
        : null;
    final String? nextPasswordError = password.isEmpty
        ? localizations.jellyfinValidationPasswordRequired
        : null;

    setState(() {
      _serverUrlError = nextUrlError;
      _usernameError = nextUsernameError;
      _passwordError = nextPasswordError;
    });

    if (nextUrlError != null ||
        nextUsernameError != null ||
        nextPasswordError != null) {
      return;
    }

    final bool didConnect = await widget.onSubmit(
      rawServerUrl: rawUrl,
      username: username,
      password: password,
    );
    if (didConnect && mounted) {
      // Clear transient password from controller memory immediately after use.
      _passwordController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final FeatureSettingsLocalizations localizations =
        FeatureSettingsLocalizations.of(context);

    final String submitLabel = widget.isSubmitting
        ? localizations.jellyfinConnectingButton
        : (widget.isReconnectMode
              ? localizations.jellyfinReconnectButton
              : localizations.jellyfinConnectButton);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassTextFieldWidget(
          key: const ValueKey<String>('jellyfin_server_url_field'),
          controller: _serverUrlController,
          label: localizations.jellyfinServerUrlLabel,
          hintText: localizations.jellyfinServerUrlHint,
          helperText: localizations.jellyfinServerUrlHelper,
          errorText: _serverUrlError,
          prefixIcon: Icons.language_rounded,
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !widget.isSubmitting,
          onChanged: (_) {
            if (_serverUrlError != null) {
              setState(() => _serverUrlError = null);
            }
          },
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('jellyfin_username_field'),
          controller: _usernameController,
          label: localizations.jellyfinUsernameLabel,
          hintText: localizations.jellyfinUsernameHint,
          errorText: _usernameError,
          prefixIcon: Icons.badge_outlined,
          keyboardType: TextInputType.text,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !widget.isSubmitting,
          autofillHints: const <String>[AutofillHints.username],
          onChanged: (_) {
            if (_usernameError != null) {
              setState(() => _usernameError = null);
            }
          },
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('jellyfin_password_field'),
          controller: _passwordController,
          label: localizations.jellyfinPasswordLabel,
          hintText: localizations.jellyfinPasswordHint,
          helperText: localizations.jellyfinPasswordHelper,
          errorText: _passwordError,
          prefixIcon: Icons.lock_outline_rounded,
          obscureText: true,
          showPasswordTooltip: localizations.jellyfinShowPasswordTooltip,
          hidePasswordTooltip: localizations.jellyfinHidePasswordTooltip,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !widget.isSubmitting,
          autofillHints: const <String>[AutofillHints.password],
          onChanged: (_) {
            if (_passwordError != null) {
              setState(() => _passwordError = null);
            }
          },
          onSubmitted: (_) => _handleSubmit(localizations),
        ),
        const SizedBox(height: OpenfinSpacing.large),
        Wrap(
          spacing: OpenfinSpacing.small,
          runSpacing: OpenfinSpacing.small,
          children: <Widget>[
            GlassActionButtonWidget(
              key: const ValueKey<String>('jellyfin_submit_button'),
              label: submitLabel,
              icon: widget.isReconnectMode
                  ? Icons.refresh_rounded
                  : Icons.login_rounded,
              onPressed: widget.isSubmitting
                  ? null
                  : () => _handleSubmit(localizations),
            ),
            if (widget.onDisconnectPressed != null)
              GlassActionButtonWidget(
                key: const ValueKey<String>('jellyfin_form_disconnect_button'),
                label: localizations.jellyfinDisconnectButton,
                icon: Icons.logout_rounded,
                variant: GlassButtonVariant.secondary,
                onPressed: widget.isSubmitting
                    ? null
                    : widget.onDisconnectPressed,
              ),
          ],
        ),
      ],
    );
  }
}
