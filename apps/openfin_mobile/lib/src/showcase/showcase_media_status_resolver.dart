import 'package:openfin_design_system/openfin_design_system.dart';

import '../l10n/generated/openfin_mobile_localizations.dart';
import 'showcase_media_item.dart';
import 'showcase_media_status.dart';

/// Shared status-resolution helper mapping curated [ShowcaseMediaItem] entries
/// and local preview request overrides to their effective [ShowcaseMediaStatus],
/// localized badge label, and semantic [GlassStatusTone].
abstract final class ShowcaseMediaStatusResolver {
  /// Resolves the effective [ShowcaseMediaStatus] for [mediaItem], accounting
  /// for local offline Seerr preview request toggles when [isCatalogueTab] is
  /// `true`.
  static ShowcaseMediaStatus resolveEffectiveStatus({
    required ShowcaseMediaItem mediaItem,
    required bool isCatalogueTab,
    required bool isCatalogueItemRequested,
  }) {
    if (!isCatalogueTab || mediaItem.status == ShowcaseMediaStatus.available) {
      return mediaItem.status;
    }
    return isCatalogueItemRequested
        ? ShowcaseMediaStatus.requested
        : ShowcaseMediaStatus.notRequested;
  }

  /// Maps [status] to its localized display label and semantic
  /// [GlassStatusTone] using [localizations].
  static ({String label, GlassStatusTone tone}) resolveStatusBadge({
    required OpenfinMobileLocalizations localizations,
    required ShowcaseMediaStatus status,
  }) {
    return switch (status) {
      ShowcaseMediaStatus.available => (
        label: localizations.showcaseStatusAvailable,
        tone: GlassStatusTone.positive,
      ),
      ShowcaseMediaStatus.requested => (
        label: localizations.showcaseStatusRequested,
        tone: GlassStatusTone.warning,
      ),
      ShowcaseMediaStatus.notRequested => (
        label: localizations.showcaseStatusNotRequested,
        tone: GlassStatusTone.neutral,
      ),
      ShowcaseMediaStatus.continueWatching => (
        label: localizations.showcaseStatusContinueWatching,
        tone: GlassStatusTone.primary,
      ),
      ShowcaseMediaStatus.watched => (
        label: localizations.showcaseStatusWatched,
        tone: GlassStatusTone.positive,
      ),
      ShowcaseMediaStatus.inProgress => (
        label: localizations.showcaseStatusInProgress,
        tone: GlassStatusTone.info,
      ),
    };
  }
}
