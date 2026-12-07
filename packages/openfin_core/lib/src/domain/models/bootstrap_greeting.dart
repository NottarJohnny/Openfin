import 'package:meta/meta.dart';

/// Immutable pure-Dart greeting metadata returned by `BootstrapGreetingService`
/// to confirm end-to-end wiring between `openfin_core` and host application
/// shells.
@immutable
final class BootstrapGreeting {
  /// Creates a [BootstrapGreeting] payload.
  const BootstrapGreeting({
    required this.applicationName,
    required this.resolvedLocaleCode,
    required this.isFallbackLocale,
    required this.corePackageName,
  });

  /// Canonical Openfin application display name.
  final String applicationName;

  /// Normalized ISO-639 language code resolved by `openfin_core`
  /// (`'en'` or `'fr'`).
  final String resolvedLocaleCode;

  /// Indicates whether [resolvedLocaleCode] fell back to English because the
  /// requested device locale is not yet supported.
  final bool isFallbackLocale;

  /// Identifier of the core package fulfilling this bootstrap contract.
  final String corePackageName;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is BootstrapGreeting &&
        other.applicationName == applicationName &&
        other.resolvedLocaleCode == resolvedLocaleCode &&
        other.isFallbackLocale == isFallbackLocale &&
        other.corePackageName == corePackageName;
  }

  @override
  int get hashCode => Object.hash(
    applicationName,
    resolvedLocaleCode,
    isFallbackLocale,
    corePackageName,
  );

  @override
  String toString() {
    return 'BootstrapGreeting('
        'applicationName: $applicationName, '
        'resolvedLocaleCode: $resolvedLocaleCode, '
        'isFallbackLocale: $isFallbackLocale, '
        'corePackageName: $corePackageName'
        ')';
  }
}
