import 'package:material_ui/material_ui.dart';

import '../components/controls/glass_segmented_control_widget.dart';
import '../components/controls/glass_segmented_option.dart';
import '../tokens/openfin_spacing.dart';

/// Domain-agnostic, zero-blur Glass pill-tabbed detail pane shell.
///
/// Renders a floating-dock-style pill tab bar at the top of a detail pane
/// (icons visible for every tab, localized label expanded smoothly only for the
/// active tab) above an [Expanded] [body] region.
///
/// Honors Openfin's `<= 2` active `BackdropFilter` GPU budget by introducing
/// **zero** backdrop blur layers of its own; the enclosing Master-Detail pane
/// provides the single background glass layer.
final class GlassTabbedDetailScaffoldWidget<T> extends StatelessWidget {
  /// Creates a [GlassTabbedDetailScaffoldWidget].
  const GlassTabbedDetailScaffoldWidget({
    required this.selectedTab,
    required this.tabs,
    required this.onTabSelected,
    required this.body,
    this.hideTabBarWhenSingleTab = true,
    this.tabBarKey,
    super.key,
  });

  /// Currently active tab value highlighted inside the pill tab bar.
  final T selectedTab;

  /// Ordered pill tab descriptors rendered in the top tab bar.
  final List<GlassSegmentedOption<T>> tabs;

  /// Callback invoked when the user selects a tab.
  final ValueChanged<T> onTabSelected;

  /// Active tab content rendered below the pill tab bar.
  final Widget body;

  /// When `true` (default) and [tabs] contains one or fewer entries, the tab
  /// bar is omitted and [body] is rendered directly to avoid a redundant
  /// single-item tab bar.
  final bool hideTabBarWhenSingleTab;

  /// Optional stable key attached to the inner [GlassSegmentedControlWidget].
  final Key? tabBarKey;

  @override
  Widget build(BuildContext context) {
    if (hideTabBarWhenSingleTab && tabs.length <= 1) {
      return body;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(
            OpenfinSpacing.medium,
            OpenfinSpacing.medium,
            OpenfinSpacing.medium,
            OpenfinSpacing.small,
          ),
          // WHY: Wrapping GlassSegmentedControlWidget(expandItems: false) in a
          // horizontal SingleChildScrollView gives it unconstrained horizontal
          // space so its internal FittedBox(fit: BoxFit.scaleDown) never shrinks
          // touch targets below 48dp on narrow 320dp portrait viewports with 4
          // localized tabs (such as French "Bibliothèque" or "Fiche média").
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: GlassSegmentedControlWidget<T>(
                key: tabBarKey,
                selectedValue: selectedTab,
                onValueChanged: onTabSelected,
                isPill: true,
                expandItems: false,
                showLabelOnlyWhenSelected: true,
                options: tabs,
              ),
            ),
          ),
        ),
        Expanded(child: body),
      ],
    );
  }
}
