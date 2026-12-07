import 'package:meta/meta.dart';

/// Pure-Dart domain descriptor representing one selectable category in the
/// Adaptive Master-Detail Settings navigation list.
@immutable
final class SettingsCategoryItem {
  /// Creates a [SettingsCategoryItem].
  const SettingsCategoryItem({
    required this.categoryId,
    required this.title,
    required this.subtitle,
  });

  /// Stable category identifier (see `OpenfinSettingsCategoryIds`).
  final String categoryId;

  /// Localized display heading for this Settings category.
  final String title;

  /// Localized concise description shown beneath [title].
  final String subtitle;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is SettingsCategoryItem &&
        other.categoryId == categoryId &&
        other.title == title &&
        other.subtitle == subtitle;
  }

  @override
  int get hashCode => Object.hash(categoryId, title, subtitle);
}
