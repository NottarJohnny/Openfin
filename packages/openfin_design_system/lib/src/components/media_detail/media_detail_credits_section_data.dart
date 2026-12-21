import 'package:material_ui/material_ui.dart';

import 'media_detail_cast_member_data.dart';
import 'media_detail_credit_row_data.dart';

/// Immutable pure-UI section descriptor combining the Key Credits block
/// ([creditRows]) and horizontal Cast rail ([castMembers]) inside Media Detail
/// views.
@immutable
final class MediaDetailCreditsSectionData {
  /// Creates an immutable [MediaDetailCreditsSectionData].
  MediaDetailCreditsSectionData({
    Iterable<MediaDetailCreditRowData> creditRows =
        const <MediaDetailCreditRowData>[],
    this.castSectionTitle,
    Iterable<MediaDetailCastMemberData> castMembers =
        const <MediaDetailCastMemberData>[],
  }) : creditRows = List<MediaDetailCreditRowData>.unmodifiable(creditRows),
       castMembers = List<MediaDetailCastMemberData>.unmodifiable(castMembers);

  /// Ordered non-empty Key Credit rows (Directors/Creators, Writers,
  /// Studios/Networks).
  final List<MediaDetailCreditRowData> creditRows;

  /// Localized heading displayed above the Cast rail (for example `Cast` /
  /// `Distribution`).
  final String? castSectionTitle;

  /// Ordered cast cards displayed inside the horizontal Cast rail.
  final List<MediaDetailCastMemberData> castMembers;

  /// Returns `true` when at least one Key Credit row is present.
  bool get hasCreditRows => creditRows.isNotEmpty;

  /// Returns `true` when at least one cast card is present.
  bool get hasCast => castMembers.isNotEmpty;

  /// Returns `true` when either [creditRows] or [castMembers] is non-empty.
  bool get hasAnyContent => hasCreditRows || hasCast;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaDetailCreditsSectionData &&
        other.castSectionTitle == castSectionTitle &&
        _areListsEqual<MediaDetailCreditRowData>(
          other.creditRows,
          creditRows,
        ) &&
        _areListsEqual<MediaDetailCastMemberData>(
          other.castMembers,
          castMembers,
        );
  }

  @override
  int get hashCode => Object.hash(
    castSectionTitle,
    Object.hashAll(creditRows),
    Object.hashAll(castMembers),
  );

  @override
  String toString() {
    return 'MediaDetailCreditsSectionData('
        'creditRowsCount: ${creditRows.length}, '
        'castSectionTitle: $castSectionTitle, '
        'castMembersCount: ${castMembers.length}'
        ')';
  }

  static bool _areListsEqual<T>(List<T> first, List<T> second) {
    if (first.length != second.length) {
      return false;
    }
    for (int itemIndex = 0; itemIndex < first.length; itemIndex += 1) {
      if (first[itemIndex] != second[itemIndex]) {
        return false;
      }
    }
    return true;
  }
}
