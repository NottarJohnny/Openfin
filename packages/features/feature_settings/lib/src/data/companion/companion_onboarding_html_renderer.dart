import 'dart:convert';

import 'package:openfin_core/openfin_core.dart';

import 'companion_html_localization_bundle.dart';

/// Renders the self-contained, zero-CDN, mobile-responsive HTML/CSS/JS Phone
/// Companion LAN onboarding portal served directly from the TV.
///
/// ### Design & Security Invariants
/// - **Zero External Dependencies**: Contains zero external `<link>`, `<script>`,
///   image, or font URLs so the portal renders identically on isolated LANs.
/// - **Centralized CSS Variables**: Declares all Liquid Glass palette, spacing,
///   and corner radius tokens in `:root { --openfin-... }` custom properties.
/// - **Dynamic Capability Filtering**: Omits disabled integration sections
///   (`WireGuard`, `Jellyfin`, `Seerr`) according to
///   [CompanionOnboardingCapabilities].
/// - **Zero Token Echo in Inline JS**: Submits and polls strictly via relative
///   paths derived from `window.location.pathname`.
abstract final class CompanionOnboardingHtmlRenderer {
  /// Renders the complete HTML5 document for [capabilities].
  static String render(CompanionOnboardingCapabilities capabilities) {
    final String initialLocale =
        CompanionHtmlLocalizationBundle.normalizeLocaleCode(
          capabilities.initialLocaleCode,
        );
    final String encodedDictionary = jsonEncode(
      CompanionHtmlLocalizationBundle.buildTranslationsMap(),
    ).replaceAll('</', r'<\/');

    final StringBuffer sectionsBuffer = StringBuffer();
    if (capabilities.isWireguardEnabled) {
      sectionsBuffer.writeln(_wireguardSectionHtml);
    }
    if (capabilities.isJellyfinEnabled) {
      sectionsBuffer.writeln(_jellyfinSectionHtml);
    }
    if (capabilities.isSeerrEnabled) {
      sectionsBuffer.writeln(_seerrSectionHtml);
    }

    return '''<!DOCTYPE html>
<html lang="$initialLocale">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta name="referrer" content="no-referrer">
  <title>Openfin TV Setup</title>
  <style>
    :root {
      --openfin-bg: #09090d;
      --openfin-glow-primary: rgba(108, 140, 255, 0.22);
      --openfin-glow-secondary: rgba(168, 85, 247, 0.16);
      --openfin-surface: rgba(24, 24, 34, 0.86);
      --openfin-surface-input: rgba(15, 16, 24, 0.92);
      --openfin-surface-border: rgba(255, 255, 255, 0.14);
      --openfin-primary: #6c8cff;
      --openfin-primary-ink: #071022;
      --openfin-text: #f3f5fb;
      --openfin-text-muted: #aeb6cc;
      --openfin-success: #34d399;
      --openfin-warning: #fbbf24;
      --openfin-danger: #f87171;
      --openfin-radius-sm: 10px;
      --openfin-radius-md: 14px;
      --openfin-radius-lg: 20px;
      --openfin-space-xs: 6px;
      --openfin-space-sm: 10px;
      --openfin-space-md: 16px;
      --openfin-space-lg: 24px;
      --openfin-font-sans: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      --openfin-font-mono: ui-monospace, SFMono-Regular, Menlo, Consolas, monospace;
    }
    * { box-sizing: border-box; }
    body {
      margin: 0;
      min-height: 100vh;
      font-family: var(--openfin-font-sans);
      color: var(--openfin-text);
      background-color: var(--openfin-bg);
      background-image:
        radial-gradient(circle at 12% 8%, var(--openfin-glow-primary), transparent 45%),
        radial-gradient(circle at 88% 14%, var(--openfin-glow-secondary), transparent 42%);
      padding: var(--openfin-space-md);
      line-height: 1.45;
    }
    .container {
      max-width: 680px;
      margin: 0 auto;
      display: flex;
      flex-direction: column;
      gap: var(--openfin-space-md);
    }
    #onboarding-form {
      display: flex;
      flex-direction: column;
      gap: var(--openfin-space-md);
    }
    .header {
      display: flex;
      justify-content: space-between;
      align-items: flex-start;
      gap: var(--openfin-space-md);
    }
    h1 {
      margin: 0 0 var(--openfin-space-xs) 0;
      font-size: 1.5rem;
      font-weight: 700;
    }
    h2 {
      margin: 0 0 var(--openfin-space-xs) 0;
      font-size: 1.12rem;
      font-weight: 600;
    }
    p {
      margin: 0;
      color: var(--openfin-text-muted);
      font-size: 0.92rem;
    }
    .lang-toggle {
      display: inline-flex;
      border-radius: 999px;
      border: 1px solid var(--openfin-surface-border);
      background: var(--openfin-surface);
      padding: 3px;
      flex-shrink: 0;
    }
    .lang-btn {
      border: 0;
      background: transparent;
      color: var(--openfin-text-muted);
      font-weight: 600;
      font-size: 0.82rem;
      padding: 6px 12px;
      border-radius: 999px;
      cursor: pointer;
    }
    .lang-btn.active {
      background: var(--openfin-primary);
      color: var(--openfin-primary-ink);
    }
    .card {
      background: var(--openfin-surface);
      border: 1px solid var(--openfin-surface-border);
      border-radius: var(--openfin-radius-lg);
      padding: var(--openfin-space-lg);
      display: flex;
      flex-direction: column;
      gap: var(--openfin-space-md);
    }
    .privacy {
      background: var(--openfin-surface);
      border: 1px solid var(--openfin-surface-border);
      border-radius: var(--openfin-radius-md);
      padding: var(--openfin-space-sm) var(--openfin-space-md);
      font-size: 0.85rem;
      color: var(--openfin-text-muted);
    }
    .field {
      display: flex;
      flex-direction: column;
      gap: var(--openfin-space-xs);
    }
    label {
      font-size: 0.86rem;
      font-weight: 600;
      color: var(--openfin-text);
    }
    input[type="text"],
    input[type="password"],
    select,
    textarea {
      width: 100%;
      padding: 12px 14px;
      border-radius: var(--openfin-radius-sm);
      border: 1px solid var(--openfin-surface-border);
      background: var(--openfin-surface-input);
      color: var(--openfin-text);
      font-family: var(--openfin-font-sans);
      font-size: 0.96rem;
    }
    textarea {
      min-height: 128px;
      resize: vertical;
      font-family: var(--openfin-font-mono);
      font-size: 0.84rem;
    }
    .checkbox-row {
      display: flex;
      align-items: center;
      gap: var(--openfin-space-sm);
      cursor: pointer;
    }
    .checkbox-row input {
      width: 18px;
      height: 18px;
      accent-color: var(--openfin-primary);
    }
    .file-row {
      display: flex;
      flex-wrap: wrap;
      align-items: center;
      gap: var(--openfin-space-sm);
    }
    .secondary-btn {
      display: inline-flex;
      align-items: center;
      justify-content: center;
      padding: 10px 16px;
      border-radius: 999px;
      border: 1px solid var(--openfin-surface-border);
      background: var(--openfin-surface-input);
      color: var(--openfin-text);
      font-weight: 600;
      font-size: 0.9rem;
      cursor: pointer;
    }
    .primary-btn {
      width: 100%;
      padding: 14px 20px;
      border: 0;
      border-radius: 999px;
      background: var(--openfin-primary);
      color: var(--openfin-primary-ink);
      font-size: 1rem;
      font-weight: 700;
      cursor: pointer;
    }
    .primary-btn:disabled {
      opacity: 0.55;
      cursor: not-allowed;
    }
    .tip {
      font-size: 0.84rem;
      color: var(--openfin-text-muted);
      border-left: 3px solid var(--openfin-primary);
      padding-left: var(--openfin-space-sm);
    }
    .error-text {
      color: var(--openfin-danger);
      font-size: 0.84rem;
      min-height: 0;
    }
    .banner-error {
      border: 1px solid var(--openfin-danger);
      color: var(--openfin-danger);
      background: var(--openfin-surface);
      border-radius: var(--openfin-radius-md);
      padding: var(--openfin-space-sm) var(--openfin-space-md);
      font-size: 0.9rem;
    }
    .step-row {
      display: flex;
      justify-content: space-between;
      align-items: center;
      gap: var(--openfin-space-sm);
      padding: var(--openfin-space-sm) var(--openfin-space-md);
      border-radius: var(--openfin-radius-md);
      border: 1px solid var(--openfin-surface-border);
      background: var(--openfin-surface-input);
    }
    .step-info {
      display: flex;
      flex-direction: column;
      gap: 2px;
    }
    .step-title {
      font-weight: 600;
      font-size: 0.95rem;
    }
    .step-detail {
      font-size: 0.83rem;
      color: var(--openfin-text-muted);
    }
    .badge {
      padding: 4px 10px;
      border-radius: 999px;
      font-size: 0.78rem;
      font-weight: 700;
      white-space: nowrap;
      border: 1px solid var(--openfin-surface-border);
    }
    .badge-succeeded { color: var(--openfin-success); border-color: var(--openfin-success); }
    .badge-staged_awaiting_sign_in,
    .badge-skipped { color: var(--openfin-warning); border-color: var(--openfin-warning); }
    .badge-failed { color: var(--openfin-danger); border-color: var(--openfin-danger); }
    .badge-in_progress { color: var(--openfin-primary); border-color: var(--openfin-primary); }
    .hidden { display: none !important; }
  </style>
</head>
<body>
  <main class="container">
    <header class="header">
      <div>
        <h1 data-i18n="pageTitle"></h1>
        <p data-i18n="pageSubtitle"></p>
      </div>
      <div class="lang-toggle" role="group" aria-label="Language">
        <button type="button" class="lang-btn" id="lang-en" data-lang="en">EN</button>
        <button type="button" class="lang-btn" id="lang-fr" data-lang="fr">FR</button>
      </div>
    </header>

    <div class="privacy" data-i18n="privacyBanner"></div>
    <div id="global-error" class="banner-error hidden" role="alert"></div>

    <form id="onboarding-form" novalidate>
      $sectionsBuffer
      <button type="submit" id="submit-btn" class="primary-btn" data-i18n="submitButton"></button>
    </form>

    <section id="status-panel" class="card hidden" aria-live="polite">
      <h2 id="status-title"></h2>
      <div id="status-steps" style="display:flex;flex-direction:column;gap:var(--openfin-space-sm);"></div>
      <p id="status-footer" class="hidden"></p>
    </section>
  </main>

  <script>
    (function () {
      const I18N = $encodedDictionary;
      let activeLang = "$initialLocale";
      const basePath = window.location.pathname.replace(/\\/+\$/, "");
      let pollHandle = null;
      let latestStatusSnapshot = null;
      let consecutivePollErrors = 0;
      const maxConsecutivePollErrors = 5;

      function hasTranslationKey(key) {
        if (!key) return false;
        const dict = I18N[activeLang] || I18N.en;
        return (
          Object.prototype.hasOwnProperty.call(dict, key) ||
          Object.prototype.hasOwnProperty.call(I18N.en, key)
        );
      }

      function t(key) {
        const dict = I18N[activeLang] || I18N.en;
        return dict[key] || I18N.en[key] || key;
      }

      function applyTranslations() {
        document.documentElement.lang = activeLang;
        document.title = t("pageTitle");
        document.querySelectorAll("[data-i18n]").forEach(function (element) {
          element.textContent = t(element.getAttribute("data-i18n"));
        });
        document.querySelectorAll("[data-i18n-placeholder]").forEach(function (element) {
          element.setAttribute("placeholder", t(element.getAttribute("data-i18n-placeholder")));
        });
        const enButton = document.getElementById("lang-en");
        const frButton = document.getElementById("lang-fr");
        if (enButton) enButton.classList.toggle("active", activeLang === "en");
        if (frButton) frButton.classList.toggle("active", activeLang === "fr");
        updateSeerrIdentifierLabel();
        if (latestStatusSnapshot !== null) {
          renderStatusSnapshot(latestStatusSnapshot);
        }
      }

      function updateSeerrIdentifierLabel() {
        const modeSelect = document.getElementById("seerr-auth-mode");
        const label = document.getElementById("seerr-identifier-label");
        if (!modeSelect || !label) return;
        label.textContent = modeSelect.value === "local"
          ? t("seerrIdentifierLocalLabel")
          : t("seerrIdentifierJellyfinLabel");
      }

      function bindSameUrlToggle(checkboxId, vpnGroupId) {
        const checkbox = document.getElementById(checkboxId);
        const vpnGroup = document.getElementById(vpnGroupId);
        if (!checkbox || !vpnGroup) return;
        function sync() {
          vpnGroup.classList.toggle("hidden", checkbox.checked);
        }
        checkbox.addEventListener("change", sync);
        sync();
      }

      function clearErrors() {
        const globalErr = document.getElementById("global-error");
        globalErr.textContent = "";
        globalErr.classList.add("hidden");
        document.querySelectorAll("[data-field-error]").forEach(function (el) {
          el.textContent = "";
        });
      }

      function showGlobalError(message) {
        const globalErr = document.getElementById("global-error");
        globalErr.textContent = message;
        globalErr.classList.remove("hidden");
      }

      function renderValidationErrors(errors) {
        if (!Array.isArray(errors) || errors.length === 0) {
          showGlobalError(t("errorCompanionOnboardingInvalidPayload"));
          return;
        }
        const unmatched = [];
        errors.forEach(function (entry) {
          const errorKey = hasTranslationKey(entry.localizationKey)
            ? entry.localizationKey
            : "errorCompanionOnboardingInvalidPayload";
          const message = t(errorKey);
          const target = document.querySelector('[data-field-error="' + entry.fieldKey + '"]');
          if (target) {
            target.textContent = message;
          } else {
            unmatched.push(message);
          }
        });
        if (unmatched.length > 0) {
          showGlobalError(unmatched.join(" "));
        }
      }

      function renderStatusSnapshot(snapshot) {
        latestStatusSnapshot = snapshot;
        const form = document.getElementById("onboarding-form");
        const panel = document.getElementById("status-panel");
        const title = document.getElementById("status-title");
        const stepsRoot = document.getElementById("status-steps");
        const footer = document.getElementById("status-footer");

        form.classList.add("hidden");
        panel.classList.remove("hidden");

        const steps = Array.isArray(snapshot.steps) ? snapshot.steps : [];
        const hasFailures = steps.some(function (step) {
          return step.status === "failed" || step.status === "skipped";
        });

        if (snapshot.phase === "completed") {
          title.textContent = hasFailures ? t("statusPartialTitle") : t("statusCompletedTitle");
          footer.textContent = t("statusCloseTabHint");
          footer.classList.remove("hidden");
        } else if (snapshot.phase === "expired") {
          title.textContent = t("statusExpiredTitle");
          footer.textContent = t("statusExpiredMessage");
          footer.classList.remove("hidden");
        } else {
          title.textContent = t("statusApplyingTitle");
          footer.classList.add("hidden");
        }

        stepsRoot.innerHTML = "";
        steps.forEach(function (step) {
          const row = document.createElement("div");
          row.className = "step-row";

          const info = document.createElement("div");
          info.className = "step-info";

          const stepTitle = document.createElement("div");
          stepTitle.className = "step-title";
          stepTitle.textContent = t("step_" + step.stepId);

          const detail = document.createElement("div");
          detail.className = "step-detail";
          const detailKey = hasTranslationKey(step.errorLocalizationKey)
            ? step.errorLocalizationKey
            : ("msg_" + step.messageKey);
          detail.textContent = t(detailKey);

          info.appendChild(stepTitle);
          info.appendChild(detail);

          const badge = document.createElement("span");
          badge.className = "badge badge-" + step.status;
          badge.textContent = t("step_status_" + step.status);

          row.appendChild(info);
          row.appendChild(badge);
          stepsRoot.appendChild(row);
        });
      }

      async function pollStatusOnce() {
        try {
          const response = await fetch(basePath + "/status", {
            method: "GET",
            cache: "no-store",
            credentials: "omit"
          });
          consecutivePollErrors = 0;
          if (response.status === 410 || response.status === 403) {
            stopPolling();
            return true;
          }
          if (!response.ok) return false;
          const snapshot = await response.json();
          renderStatusSnapshot(snapshot);
          if (
            snapshot.phase === "completed" ||
            snapshot.phase === "failed" ||
            snapshot.phase === "expired"
          ) {
            stopPolling();
            return true;
          }
          return false;
        } catch (_pollError) {
          consecutivePollErrors += 1;
          if (consecutivePollErrors >= maxConsecutivePollErrors) {
            stopPolling();
            return true;
          }
          return false;
        }
      }

      function stopPolling() {
        if (pollHandle !== null) {
          clearInterval(pollHandle);
          pollHandle = null;
        }
      }

      function buildPayload() {
        const payload = {};
        const wgConfig = document.getElementById("wg-config");
        const wgName = document.getElementById("wg-name");
        if (wgConfig) {
          const configText = wgConfig.value.trim();
          const profileName = wgName ? wgName.value.trim() : "";
          if (configText || profileName) {
            payload.wireguard = { configText: configText, profileName: profileName };
          }
        }

        const jfWeb = document.getElementById("jf-web-url");
        if (jfWeb) {
          const jfVpn = document.getElementById("jf-vpn-url");
          const jfSame = document.getElementById("jf-same-url");
          const jfUser = document.getElementById("jf-username");
          const jfPass = document.getElementById("jf-password");
          const webVal = jfWeb.value.trim();
          const vpnVal = jfVpn ? jfVpn.value.trim() : "";
          const sameVal = jfSame ? jfSame.checked : false;
          const userVal = jfUser ? jfUser.value.trim() : "";
          const passVal = jfPass ? jfPass.value : "";
          if (webVal || vpnVal || sameVal || userVal || passVal) {
            payload.jellyfin = {
              webServerUrl: webVal,
              vpnServerUrl: vpnVal,
              useSameUrlForVpn: sameVal,
              username: userVal,
              password: passVal
            };
          }
        }

        const srWeb = document.getElementById("sr-web-url");
        if (srWeb) {
          const srVpn = document.getElementById("sr-vpn-url");
          const srSame = document.getElementById("sr-same-url");
          const srMode = document.getElementById("seerr-auth-mode");
          const srIdent = document.getElementById("sr-identifier");
          const srPass = document.getElementById("sr-password");
          const webVal = srWeb.value.trim();
          const vpnVal = srVpn ? srVpn.value.trim() : "";
          const sameVal = srSame ? srSame.checked : false;
          const identVal = srIdent ? srIdent.value.trim() : "";
          const passVal = srPass ? srPass.value : "";
          if (webVal || vpnVal || sameVal || identVal || passVal) {
            payload.seerr = {
              webServerUrl: webVal,
              vpnServerUrl: vpnVal,
              useSameUrlForVpn: sameVal,
              authMode: srMode ? srMode.value : "jellyfin",
              identifier: identVal,
              password: passVal
            };
          }
        }
        return payload;
      }

      document.querySelectorAll("[data-lang]").forEach(function (btn) {
        btn.addEventListener("click", function () {
          activeLang = btn.getAttribute("data-lang");
          applyTranslations();
        });
      });

      const seerrModeEl = document.getElementById("seerr-auth-mode");
      if (seerrModeEl) {
        seerrModeEl.addEventListener("change", updateSeerrIdentifierLabel);
      }

      const fileInput = document.getElementById("wg-file-input");
      if (fileInput) {
        fileInput.addEventListener("change", function () {
          const file = fileInput.files && fileInput.files[0];
          if (!file) return;
          const fileLabel = document.getElementById("wg-file-label");
          if (fileLabel) {
            fileLabel.textContent = t("wireguardFileSelected") + " " + file.name;
          }
          const wgName = document.getElementById("wg-name");
          if (wgName && !wgName.value.trim()) {
            wgName.value = file.name.replace(/\\.conf\$/i, "");
          }
          const reader = new FileReader();
          reader.onload = function () {
            const wgConfig = document.getElementById("wg-config");
            if (wgConfig && typeof reader.result === "string") {
              wgConfig.value = reader.result;
            }
          };
          reader.readAsText(file);
        });
      }

      bindSameUrlToggle("jf-same-url", "jf-vpn-group");
      bindSameUrlToggle("sr-same-url", "sr-vpn-group");

      const form = document.getElementById("onboarding-form");
      form.addEventListener("submit", async function (event) {
        event.preventDefault();
        clearErrors();
        const submitBtn = document.getElementById("submit-btn");
        submitBtn.disabled = true;
        submitBtn.textContent = t("submittingButton");
        try {
          const response = await fetch(basePath + "/submit", {
            method: "POST",
            headers: { "Content-Type": "application/json" },
            cache: "no-store",
            credentials: "omit",
            body: JSON.stringify(buildPayload())
          });
          if (response.status === 202) {
            consecutivePollErrors = 0;
            renderStatusSnapshot({ phase: "applying", steps: [] });
            const isTerminal = await pollStatusOnce();
            if (!isTerminal) {
              pollHandle = setInterval(pollStatusOnce, 500);
            }
            return;
          }
          if (response.status === 413) {
            showGlobalError(t("statusPayloadTooLarge"));
          } else if (response.status === 410 || response.status === 403) {
            renderStatusSnapshot({ phase: "expired", steps: [] });
          } else if (response.status === 400) {
            const data = await response.json().catch(function () { return {}; });
            renderValidationErrors(data.errors);
          } else {
            showGlobalError(t("statusNetworkError"));
          }
        } catch (_submitError) {
          showGlobalError(t("statusNetworkError"));
        } finally {
          submitBtn.disabled = false;
          submitBtn.textContent = t("submitButton");
        }
      });

      applyTranslations();
    })();
  </script>
</body>
</html>''';
  }

  static const String _wireguardSectionHtml = '''
      <section class="card" id="section-wireguard">
        <div>
          <h2 data-i18n="wireguardTitle"></h2>
          <p data-i18n="wireguardSubtitle"></p>
        </div>
        <div class="file-row">
          <label class="secondary-btn" for="wg-file-input" data-i18n="wireguardUploadBtn"></label>
          <input type="file" id="wg-file-input" accept=".conf,text/plain" class="hidden">
          <span id="wg-file-label" class="step-detail"></span>
        </div>
        <div class="field">
          <label for="wg-name" data-i18n="wireguardProfileNameLabel"></label>
          <input type="text" id="wg-name" autocomplete="off" data-i18n-placeholder="wireguardProfileNamePlaceholder">
        </div>
        <div class="field">
          <label for="wg-config" data-i18n="wireguardConfigLabel"></label>
          <textarea id="wg-config" spellcheck="false" data-i18n-placeholder="wireguardConfigPlaceholder"></textarea>
          <div class="error-text" data-field-error="wireguard.configText"></div>
          <div class="error-text" data-field-error="wireguard"></div>
        </div>
      </section>''';

  static const String _jellyfinSectionHtml = '''
      <section class="card" id="section-jellyfin">
        <div>
          <h2 data-i18n="jellyfinTitle"></h2>
          <p data-i18n="jellyfinSubtitle"></p>
        </div>
        <div class="field">
          <label for="jf-web-url" data-i18n="jellyfinWebUrlLabel"></label>
          <input type="text" id="jf-web-url" inputmode="url" autocapitalize="off" autocomplete="off" data-i18n-placeholder="jellyfinWebUrlPlaceholder">
          <div class="error-text" data-field-error="jellyfin.webServerUrl"></div>
        </div>
        <label class="checkbox-row">
          <input type="checkbox" id="jf-same-url">
          <span data-i18n="useSameUrlLabel"></span>
        </label>
        <div class="field" id="jf-vpn-group">
          <label for="jf-vpn-url" data-i18n="jellyfinVpnUrlLabel"></label>
          <input type="text" id="jf-vpn-url" inputmode="url" autocapitalize="off" autocomplete="off" data-i18n-placeholder="jellyfinVpnUrlPlaceholder">
          <div class="error-text" data-field-error="jellyfin.vpnServerUrl"></div>
        </div>
        <div class="tip" data-i18n="jellyfinQuickConnectTip"></div>
        <div class="field">
          <label for="jf-username" data-i18n="jellyfinUsernameLabel"></label>
          <input type="text" id="jf-username" autocapitalize="off" autocomplete="off" data-i18n-placeholder="jellyfinUsernamePlaceholder">
          <div class="error-text" data-field-error="jellyfin.username"></div>
        </div>
        <div class="field">
          <label for="jf-password" data-i18n="jellyfinPasswordLabel"></label>
          <input type="password" id="jf-password" autocomplete="off" data-i18n-placeholder="jellyfinPasswordPlaceholder">
          <div class="error-text" data-field-error="jellyfin.password"></div>
          <div class="error-text" data-field-error="jellyfin"></div>
        </div>
      </section>''';

  static const String _seerrSectionHtml = '''
      <section class="card" id="section-seerr">
        <div>
          <h2 data-i18n="seerrTitle"></h2>
          <p data-i18n="seerrSubtitle"></p>
        </div>
        <div class="field">
          <label for="sr-web-url" data-i18n="seerrWebUrlLabel"></label>
          <input type="text" id="sr-web-url" inputmode="url" autocapitalize="off" autocomplete="off" data-i18n-placeholder="seerrWebUrlPlaceholder">
          <div class="error-text" data-field-error="seerr.webServerUrl"></div>
        </div>
        <label class="checkbox-row">
          <input type="checkbox" id="sr-same-url">
          <span data-i18n="useSameUrlLabel"></span>
        </label>
        <div class="field" id="sr-vpn-group">
          <label for="sr-vpn-url" data-i18n="seerrVpnUrlLabel"></label>
          <input type="text" id="sr-vpn-url" inputmode="url" autocapitalize="off" autocomplete="off" data-i18n-placeholder="seerrVpnUrlPlaceholder">
          <div class="error-text" data-field-error="seerr.vpnServerUrl"></div>
        </div>
        <div class="field">
          <label for="seerr-auth-mode" data-i18n="seerrAuthModeLabel"></label>
          <select id="seerr-auth-mode">
            <option value="jellyfin" data-i18n="seerrAuthModeJellyfin"></option>
            <option value="local" data-i18n="seerrAuthModeLocal"></option>
          </select>
          <div class="error-text" data-field-error="seerr.authMode"></div>
        </div>
        <div class="field">
          <label for="sr-identifier" id="seerr-identifier-label" data-i18n="seerrIdentifierJellyfinLabel"></label>
          <input type="text" id="sr-identifier" autocapitalize="off" autocomplete="off" data-i18n-placeholder="seerrIdentifierPlaceholder">
          <div class="error-text" data-field-error="seerr.identifier"></div>
        </div>
        <div class="field">
          <label for="sr-password" data-i18n="seerrPasswordLabel"></label>
          <input type="password" id="sr-password" autocomplete="off" data-i18n-placeholder="seerrPasswordPlaceholder">
          <div class="error-text" data-field-error="seerr.password"></div>
          <div class="error-text" data-field-error="seerr"></div>
        </div>
      </section>''';
}
