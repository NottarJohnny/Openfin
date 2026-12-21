import 'media_cast_member.dart';

/// Pure-Dart normalization and deduplication rules shared by Jellyfin and Seerr
/// credits mappers.
///
/// Guarantees deterministic case-insensitive deduplication for Key Credit names
/// and ID-first deduplication plus upper-bound capping for Cast members.
abstract final class MediaCreditsNormalizer {
  /// Maximum number of cast cards retained for horizontal rail display.
  static const int maxCastCount = 20;

  /// Trims, removes blank strings, and deduplicates [rawNames]
  /// case-insensitively while preserving first-seen capitalization and order.
  static List<String> deduplicateNames(Iterable<String?> rawNames) {
    final Set<String> seenLowercaseNames = <String>{};
    final List<String> normalizedNames = <String>[];

    for (final String? rawName in rawNames) {
      final String? trimmedName = _normalizeOptionalText(rawName);
      if (trimmedName == null) {
        continue;
      }

      // WHY: Metadata providers frequently return repeated crew or studio
      // entries with inconsistent casing (for example "A24" vs "a24" or
      // credited twice across multiple writing jobs). Deduplicating on
      // lowercase while storing the first-seen trimmed value preserves the
      // provider's canonical capitalization and billing order.
      final String normalizedKey = trimmedName.toLowerCase();
      if (seenLowercaseNames.add(normalizedKey)) {
        normalizedNames.add(trimmedName);
      }
    }

    return List<String>.unmodifiable(normalizedNames);
  }

  /// Trims, deduplicates, and caps [rawCastMembers] to at most [maxCount]
  /// entries (defaults to [maxCastCount], `20`).
  ///
  /// Cast entries with blank names are omitted. When a non-empty person `id`
  /// is present, deduplication keys on the normalized `id` so distinct actors
  /// sharing a name are not accidentally collapsed; when `id` is absent,
  /// deduplication falls back to the normalized lowercase trimmed `name`.
  static List<MediaCastMember> deduplicateAndCapCast(
    Iterable<MediaCastMember> rawCastMembers, {
    int maxCount = maxCastCount,
  }) {
    if (maxCount <= 0) {
      return const <MediaCastMember>[];
    }

    final Set<String> seenPersonIds = <String>{};
    final Set<String> seenLowercaseNames = <String>{};
    final List<MediaCastMember> normalizedCast = <MediaCastMember>[];

    for (final MediaCastMember rawMember in rawCastMembers) {
      if (normalizedCast.length >= maxCount) {
        break;
      }

      final String? normalizedName = _normalizeOptionalText(rawMember.name);
      if (normalizedName == null) {
        continue;
      }

      final String? normalizedId = _normalizeOptionalText(rawMember.id);
      final String normalizedLowercaseName = normalizedName.toLowerCase();

      // WHY: Prioritize provider person `id` over display name so two distinct
      // actors who happen to share a name remain distinct when both have IDs,
      // while entries lacking an ID still deduplicate cleanly against earlier
      // entries by case-insensitive name.
      if (normalizedId != null) {
        final String normalizedIdKey = normalizedId.toLowerCase();
        if (!seenPersonIds.add(normalizedIdKey)) {
          continue;
        }
        seenLowercaseNames.add(normalizedLowercaseName);
      } else {
        if (!seenLowercaseNames.add(normalizedLowercaseName)) {
          continue;
        }
      }

      normalizedCast.add(
        MediaCastMember(
          id: normalizedId,
          name: normalizedName,
          role: _normalizeOptionalText(rawMember.role),
          profileImageUrl: _normalizeOptionalText(rawMember.profileImageUrl),
        ),
      );
    }

    return List<MediaCastMember>.unmodifiable(normalizedCast);
  }

  static String? _normalizeOptionalText(String? rawValue) {
    if (rawValue == null) {
      return null;
    }
    final String trimmedValue = rawValue.trim();
    if (trimmedValue.isEmpty) {
      return null;
    }
    return trimmedValue;
  }
}
