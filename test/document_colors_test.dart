import 'package:design_maker/widgets/color_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'ColorPickerSheet shows document colors and applies eyedropper color',
    (tester) async {
      ColorSelection? latest;
      const docColor = Color(0xFF0F766E);
      const sampledColor = Color(0xFFD62828);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => ColorPickerSheet.show(
                  context,
                  initial: const Color(0xFF111111),
                  documentColors: const [docColor],
                  onPickFromCanvas: () async => sampledColor,
                  onColorChanged: (sel) => latest = sel,
                ),
                child: const Text('Pick'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Pick'));
      await tester.pumpAndSettle();

      expect(find.text('Document colors'), findsOneWidget);
      expect(find.byTooltip('Pick color from canvas'), findsOneWidget);

      await tester.ensureVisible(find.byTooltip('Pick color from canvas'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Pick color from canvas'));
      await tester.pumpAndSettle();
      expect(latest?.color.toARGB32(), sampledColor.toARGB32());
    },
  );
}
