import 'package:material_ui/material_ui.dart';

/// Immutable pure-UI descriptor for a single actor card rendered inside
/// `MediaDetailCastRailWidget`.
@immutable
final class MediaDetailCastMemberData {
  /// Creates an immutable [MediaDetailCastMemberData].
  const MediaDetailCastMemberData({
    required this.memberKey,
    required this.name,
    required this.semanticsLabel,
    this.role,
    this.profileImageUrl,
  });

  /// Stable identifier used as the card's `ValueKey`.
  final String memberKey;

  /// Actor's full display name.
  final String name;

  /// Optional character role displayed below [name] when non-empty.
  final String? role;

  /// Optional remote portrait image URL (`2:3` headshot).
  final String? profileImageUrl;

  /// Localized screen-reader announcement (for example
  /// `"Keanu Reeves as Neo"` or `"Keanu Reeves"` when [role] is absent).
  final String semanticsLabel;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) {
      return true;
    }
    return other is MediaDetailCastMemberData &&
        other.memberKey == memberKey &&
        other.name == name &&
        other.role == role &&
        other.profileImageUrl == profileImageUrl &&
        other.semanticsLabel == semanticsLabel;
  }

  @override
  int get hashCode =>
      Object.hash(memberKey, name, role, profileImageUrl, semanticsLabel);

  @override
  String toString() {
    return 'MediaDetailCastMemberData('
        'memberKey: $memberKey, '
        'name: $name, '
        'role: $role'
        ')';
  }
}
