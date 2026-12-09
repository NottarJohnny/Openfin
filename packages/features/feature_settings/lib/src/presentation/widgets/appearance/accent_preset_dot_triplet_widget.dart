import 'package:material_ui/material_ui.dart';
import 'package:openfin_core/openfin_core.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

/// Compact three-dot color preview representing a curated 3-role
/// [OpenfinAccentPalette] (**Primary**, **Secondary**, **Tertiary**) inside
/// preset selection chips.
final class AccentPresetDotTripletWidget extends StatelessWidget {
  /// Creates an [AccentPresetDotTripletWidget].
  const AccentPresetDotTripletWidget({required this.palette, super.key});

  /// Single-occurrence mini swatch dot diameter inside curated preset chips.
  static const double _swatchDotDiameter = 10.0;

  /// 3-role accent palette rendered as three circular color dots.
  final OpenfinAccentPalette palette;

  @override
  Widget build(BuildContext context) {
    final List<int> roleColorValues = <int>[
      palette.primaryColorValue,
      palette.secondaryColorValue,
      palette.tertiaryColorValue,
    ];

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        for (
          int index = 0;
          index < roleColorValues.length;
          index++
        ) ...<Widget>[
          if (index > 0) const SizedBox(width: OpenfinSpacing.extraExtraSmall),
          DecoratedBox(
            decoration: BoxDecoration(
              color: Color(roleColorValues[index]),
              shape: BoxShape.circle,
            ),
            child: const SizedBox(
              width: _swatchDotDiameter,
              height: _swatchDotDiameter,
            ),
          ),
        ],
      ],
    );
  }
}
