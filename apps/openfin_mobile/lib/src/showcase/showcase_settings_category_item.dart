import 'package:material_ui/material_ui.dart';

import 'showcase_settings_category_id.dart';

/// Immutable descriptor for a row inside the `Settings` Master category list.
@immutable
final class ShowcaseSettingsCategoryItem {
  /// Creates a [ShowcaseSettingsCategoryItem].
  const ShowcaseSettingsCategoryItem({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  /// Strongly typed category identifier.
  final ShowcaseSettingsCategoryId id;

  /// Localized primary title displayed on the category card.
  final String title;

  /// Localized secondary summary displayed beneath [title].
  final String subtitle;

  /// Leading icon representing the settings category.
  final IconData icon;
}
