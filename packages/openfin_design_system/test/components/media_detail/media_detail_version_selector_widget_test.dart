import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openfin_design_system/openfin_design_system.dart';

void main() {
  group('MediaDetailVersionSelectorWidgetTest', () {
    Widget wrapWithTheme(Widget child, {bool reducedTransparency = false}) {
      final ThemeData darkTheme = OpenfinThemeBuilder.buildThemeData(
        configuration: OpenfinThemeConfiguration(
          reducedTransparency: reducedTransparency,
        ),
        brightness: Brightness.dark,
      );
      return MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: Center(child: child)),
      );
    }

    MediaDetailVersionSelectorData buildSelector({
      required ValueChanged<String> onSelected,
      String selectedOptionId = 'src-4k',
    }) {
      return MediaDetailVersionSelectorData(
        label: 'Version',
        pickerTitle: 'Choose version',
        closeTooltip: 'Close',
        tooltip: 'Select media version',
        selectedOptionId: selectedOptionId,
        options: const <MediaDetailVersionOptionData>[
          MediaDetailVersionOptionData(
            id: 'src-4k',
            label: '4K Remux',
            subtitle: '4K · HDR10 · HEVC · MKV · 58 Mbps',
          ),
          MediaDetailVersionOptionData(
            id: 'src-1080p',
            label: '1080p Web-DL',
            subtitle: '1080p · H.264 · MP4 · 9 Mbps',
          ),
        ],
        onSelected: onSelected,
      );
    }

    // Context: MediaDetailVersionSelectorWidget is rendered in standard mode and compact mode, tapped to open the picker dialog, and an alternative version is selected.
    // Expected result: Both modes mount zero BackdropFilter layers on the trigger, open MediaDetailVersionPickerDialogWidget on tap, and invoke onSelected with the chosen option ID.
    testWidgets(
      'build_standardAndCompactModes_opensDialogAndInvokesSelectionCallback',
      (WidgetTester tester) async {
        String? selectedInStandard;
        await tester.pumpWidget(
          wrapWithTheme(
            MediaDetailVersionSelectorWidget(
              selector: buildSelector(
                onSelected: (String id) => selectedInStandard = id,
              ),
            ),
          ),
        );

        expect(find.text('Version · 4K Remux'), findsOneWidget);
        expect(find.text('4K · HDR10 · HEVC · MKV · 58 Mbps'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(find.byType(MediaDetailVersionSelectorWidget));
        await tester.pumpAndSettle();

        expect(find.text('Choose version'), findsOneWidget);
        expect(find.text('1080p Web-DL'), findsOneWidget);

        await tester.tap(find.text('1080p Web-DL'));
        await tester.pumpAndSettle();

        expect(selectedInStandard, 'src-1080p');
        expect(find.text('Choose version'), findsNothing);

        String? selectedInCompact;
        await tester.pumpWidget(
          wrapWithTheme(
            MediaDetailVersionSelectorWidget(
              isCompact: true,
              selector: buildSelector(
                selectedOptionId: 'src-1080p',
                onSelected: (String id) => selectedInCompact = id,
              ),
            ),
          ),
        );

        expect(find.text('1080p Web-DL'), findsOneWidget);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(find.byType(MediaDetailVersionSelectorWidget));
        await tester.pumpAndSettle();

        await tester.tap(find.text('4K Remux'));
        await tester.pumpAndSettle();

        expect(selectedInCompact, 'src-4k');
      },
    );

    // Context: Reduced Transparency mode is enabled for both the trigger widget and the opened version picker dialog.
    // Expected result: Renders cleanly with opaque fallbacks and mounts zero BackdropFilter widgets.
    testWidgets('build_reducedTransparencyMode_rendersOpaqueFallbackCleanly', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        wrapWithTheme(
          MediaDetailVersionSelectorWidget(
            selector: buildSelector(onSelected: (_) {}),
          ),
          reducedTransparency: true,
        ),
      );

      expect(find.text('Version · 4K Remux'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);

      await tester.tap(find.byType(MediaDetailVersionSelectorWidget));
      await tester.pumpAndSettle();

      expect(find.text('Choose version'), findsOneWidget);
      expect(find.byType(BackdropFilter), findsNothing);
    });
  });
}
