import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

import '../../../l10n/generated/feature_movies_localizations.dart';

/// Top-left Movies library scope control rendered inside
/// `MoviesTopControlBarWidget`.
///
/// Displays a horizontally scrollable Glass pill strip (`All` + each Jellyfin
/// movie library) when the user has 2 or more movie libraries, or a discrete
/// header title when 1 or fewer movie libraries exist.
final class MoviesLibrarySelectorWidget extends StatelessWidget {
  /// Creates a [MoviesLibrarySelectorWidget].
  const MoviesLibrarySelectorWidget({
    required this.libraries,
    required this.selectedLibraryId,
    required this.onLibrarySelected,
    super.key,
  });

  /// Available Jellyfin movie libraries for the authenticated user.
  final List<JellyfinMovieLibrary> libraries;

  /// Currently selected library ID, or `null` when **All** libraries are
  /// active.
  final String? selectedLibraryId;

  /// Callback invoked when the user taps a library pill (`null` for **All**).
  final ValueChanged<String?> onLibrarySelected;

  @override
  Widget build(BuildContext context) {
    final FeatureMoviesLocalizations l10n = FeatureMoviesLocalizations.of(
      context,
    );
    final ColorScheme colorScheme = Theme.of(context).colorScheme;
    final TextTheme textTheme = Theme.of(context).textTheme;

    if (libraries.length < 2) {
      final String headerTitle = libraries.length == 1
          ? libraries.first.name
          : l10n.moviesHeaderTitle;
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          headerTitle,
          key: const ValueKey<String>('movies_single_library_header'),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.titleLarge?.copyWith(color: colorScheme.onSurface),
        ),
      );
    }

    return SingleChildScrollView(
      key: const ValueKey<String>('movies_library_pill_selector'),
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          GlassChipWidget(
            key: const ValueKey<String>('movies_library_pill_all'),
            label: l10n.moviesLibraryAllLabel,
            isSelected: selectedLibraryId == null,
            onSelected: () => onLibrarySelected(null),
          ),
          for (final JellyfinMovieLibrary library in libraries) ...<Widget>[
            const SizedBox(width: OpenfinSpacing.extraSmall),
            GlassChipWidget(
              key: ValueKey<String>('movies_library_pill_${library.id}'),
              label: library.name,
              isSelected: selectedLibraryId == library.id,
              onSelected: () => onLibrarySelected(library.id),
            ),
          ],
        ],
      ),
    );
  }
}
