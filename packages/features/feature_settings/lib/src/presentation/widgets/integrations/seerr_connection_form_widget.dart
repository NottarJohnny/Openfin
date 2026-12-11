import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_settings_localizations.dart';

/// Callback signature submitted when the Seerr sign-in form passes local
/// validation.
typedef SeerrConnectFormSubmitCallback =
    Future<bool> Function({
      required String rawServerUrl,
      required SeerrAuthMode authMode,
      required String accountIdentifier,
      required String password,
    });

/// Zero-blur Glass form for first-time Seerr sign-in and expired-session
/// reconnection inside Settings → Integrations.
///
/// Pre-fills server URL, authentication mode, and username (never password)
/// whenever [initialCredentials] is supplied (for example after `401` session
/// expiry) and clears the transient password field upon successful submission.
final class SeerrConnectionFormWidget extends StatefulWidget {
  /// Creates a [SeerrConnectionFormWidget].
  const SeerrConnectionFormWidget({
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

  /// Optional existing passwordless credentials used to pre-fill server URL,
  /// auth mode, and username on reconnection.
  final SeerrSessionCredentials? initialCredentials;

  /// Callback invoked after client-side URL and required-field validation pass.
  final SeerrConnectFormSubmitCallback onSubmit;

  /// Optional callback allowing the user to clear an expired or vault-errored
  /// configuration instead of reconnecting.
  final VoidCallback? onDisconnectPressed;

  @override
  State<SeerrConnectionFormWidget> createState() =>
      _SeerrConnectionFormWidgetState();
}

final class _SeerrConnectionFormWidgetState
    extends State<SeerrConnectionFormWidget> {
  late final TextEditingController _serverUrlController;
  late final TextEditingController _identifierController;
  late final TextEditingController _passwordController;
  late SeerrAuthMode _selectedAuthMode;

  String? _serverUrlError;
  String? _identifierError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    final SeerrSessionCredentials? initial = widget.initialCredentials;
    _serverUrlController = TextEditingController(
      text: initial?.serverUrl ?? '',
    );
    _identifierController = TextEditingController(
      text: initial?.username ?? '',
    );
    _passwordController = TextEditingController();
    _selectedAuthMode = initial?.authMode ?? SeerrAuthMode.jellyfin;
  }

  @override
  void didUpdateWidget(covariant SeerrConnectionFormWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final SeerrSessionCredentials? previous = oldWidget.initialCredentials;
    final SeerrSessionCredentials? current = widget.initialCredentials;
    if (previous != current && current != null) {
      if (_serverUrlController.text.trim().isEmpty) {
        _serverUrlController.text = current.serverUrl;
      }
      if (_identifierController.text.trim().isEmpty) {
        _identifierController.text = current.username;
      }
      _selectedAuthMode = current.authMode;
    }
  }

  @override
  void dispose() {
    _serverUrlController.dispose();
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit(FeatureSettingsLocalizations localizations) async {
    if (widget.isSubmitting) {
      return;
    }

    final String rawUrl = _serverUrlController.text;
    final String identifier = _identifierController.text.trim();
    final String password = _passwordController.text;

    String? nextUrlError;
    if (OpenfinServerUrlValidator.isExplicitCleartextHttpUrl(rawUrl)) {
      nextUrlError = localizations.errorInsecureHttpUrlRejected;
    } else if (OpenfinServerUrlValidator.tryNormalizeUserInputUrl(rawUrl) ==
        null) {
      nextUrlError = localizations.errorInvalidServerUrl;
    }

    final String? nextIdentifierError = identifier.isEmpty
        ? localizations.seerrValidationIdentifierRequired
        : null;
    final String? nextPasswordError = password.isEmpty
        ? localizations.seerrValidationPasswordRequired
        : null;

    setState(() {
      _serverUrlError = nextUrlError;
      _identifierError = nextIdentifierError;
      _passwordError = nextPasswordError;
    });

    if (nextUrlError != null ||
        nextIdentifierError != null ||
        nextPasswordError != null) {
      return;
    }

    final bool didConnect = await widget.onSubmit(
      rawServerUrl: rawUrl,
      authMode: _selectedAuthMode,
      accountIdentifier: identifier,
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
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    final bool isJellyfinMode = _selectedAuthMode == SeerrAuthMode.jellyfin;
    final String submitLabel = widget.isSubmitting
        ? localizations.seerrConnectingButton
        : (widget.isReconnectMode
              ? localizations.seerrReconnectButton
              : localizations.seerrConnectButton);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        GlassTextFieldWidget(
          key: const ValueKey<String>('seerr_server_url_field'),
          controller: _serverUrlController,
          label: localizations.seerrServerUrlLabel,
          hintText: localizations.seerrServerUrlHint,
          helperText: localizations.seerrServerUrlHelper,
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
        Text(
          localizations.seerrAuthModeLabel,
          style: textTheme.labelLarge?.copyWith(color: colorScheme.onSurface),
        ),
        const SizedBox(height: OpenfinSpacing.extraSmall),
        GlassSegmentedControlWidget<SeerrAuthMode>(
          key: const ValueKey<String>('seerr_auth_mode_selector'),
          selectedValue: _selectedAuthMode,
          isPill: true,
          autoCollapseInactiveLabels: true,
          options: <GlassSegmentedOption<SeerrAuthMode>>[
            GlassSegmentedOption<SeerrAuthMode>(
              value: SeerrAuthMode.jellyfin,
              label: localizations.seerrAuthModeJellyfin,
              icon: Icons.movie_filter_outlined,
            ),
            GlassSegmentedOption<SeerrAuthMode>(
              value: SeerrAuthMode.local,
              label: localizations.seerrAuthModeLocal,
              icon: Icons.person_outline_rounded,
            ),
          ],
          onValueChanged: (SeerrAuthMode selectedMode) {
            if (widget.isSubmitting) {
              return;
            }
            setState(() {
              _selectedAuthMode = selectedMode;
              _identifierError = null;
            });
          },
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('seerr_identifier_field'),
          controller: _identifierController,
          label: isJellyfinMode
              ? localizations.seerrUsernameLabel
              : localizations.seerrEmailLabel,
          hintText: isJellyfinMode
              ? localizations.seerrUsernameHint
              : localizations.seerrEmailHint,
          errorText: _identifierError,
          prefixIcon: isJellyfinMode
              ? Icons.badge_outlined
              : Icons.email_outlined,
          keyboardType: isJellyfinMode
              ? TextInputType.text
              : TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          autocorrect: false,
          enableSuggestions: false,
          enabled: !widget.isSubmitting,
          autofillHints: <String>[
            isJellyfinMode ? AutofillHints.username : AutofillHints.email,
          ],
          onChanged: (_) {
            if (_identifierError != null) {
              setState(() => _identifierError = null);
            }
          },
        ),
        const SizedBox(height: OpenfinSpacing.medium),
        GlassTextFieldWidget(
          key: const ValueKey<String>('seerr_password_field'),
          controller: _passwordController,
          label: localizations.seerrPasswordLabel,
          hintText: localizations.seerrPasswordHint,
          helperText: localizations.seerrPasswordHelper,
          errorText: _passwordError,
          prefixIcon: Icons.lock_outline_rounded,
          obscureText: true,
          showPasswordTooltip: localizations.seerrShowPasswordTooltip,
          hidePasswordTooltip: localizations.seerrHidePasswordTooltip,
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
              key: const ValueKey<String>('seerr_submit_button'),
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
                key: const ValueKey<String>('seerr_form_disconnect_button'),
                label: localizations.seerrDisconnectButton,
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
