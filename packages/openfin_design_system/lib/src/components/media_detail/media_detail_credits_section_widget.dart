import 'package:material_ui/material_ui.dart';

import '../../tokens/openfin_spacing.dart';
import 'media_detail_cast_rail_widget.dart';
import 'media_detail_credits_section_data.dart';
import 'media_detail_key_credits_block_widget.dart';

/// Composes the Extended Metadata & Credits section inside Media Detail views:
/// a zero-blur [MediaDetailKeyCreditsBlockWidget] followed by a zero-blur
/// horizontal [MediaDetailCastRailWidget].
///
/// Omits empty subsections cleanly with zero dead vertical whitespace and
/// collapses to `SizedBox.shrink()` when neither Key Credits nor Cast exist.
final class MediaDetailCreditsSectionWidget extends StatelessWidget {
  /// Creates a [MediaDetailCreditsSectionWidget].
  const MediaDetailCreditsSectionWidget({required this.section, super.key});

  /// Pure-UI credits section descriptor.
  final MediaDetailCreditsSectionData section;

  @override
  Widget build(BuildContext context) {
    if (!section.hasAnyContent) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (section.hasCreditRows)
          MediaDetailKeyCreditsBlockWidget(rows: section.creditRows),
        if (section.hasCreditRows && section.hasCast)
          const SizedBox(height: OpenfinSpacing.medium),
        if (section.hasCast)
          MediaDetailCastRailWidget(
            sectionTitle: section.castSectionTitle ?? '',
            castMembers: section.castMembers,
          ),
      ],
    );
  }
}
