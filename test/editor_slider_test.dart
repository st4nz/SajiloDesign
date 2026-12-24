import 'package:design_maker/widgets/editor_slider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('SajiloSlider snaps to defaultValue and honors divisions', (
    tester,
  ) async {
    double val = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: StatefulBuilder(
                builder: (context, setState) => SajiloSlider(
                  value: val,
                  min: 0,
                  max: 100,
                  defaultValue: 50,
                  label: 'Test',
                  valueText: '${val.round()}',
                  onChanged: (v) => setState(() => val = v),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    // Tapping near the center snaps directly to defaultValue (50).
    await tester.tapAt(tester.getCenter(find.byType(SajiloSlider)));
    await tester.pumpAndSettle();
    expect(val, 50);

    // Dragging to the right edge reaches max (100).
    await tester.drag(find.byType(SajiloSlider), const Offset(160, 0));
    await tester.pumpAndSettle();
    expect(val, 100);

    // Re-mount with discrete divisions and check snapping.
    double stepVal = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: StatefulBuilder(
                builder: (context, setState) => SajiloSlider(
                  value: stepVal,
                  min: 0,
                  max: 3,
                  divisions: 3,
                  onChanged: (v) => setState(() => stepVal = v),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tapAt(
      tester.getTopLeft(find.byType(SajiloSlider)) + const Offset(105, 20),
    );
    await tester.pumpAndSettle();
    expect(stepVal, 1.0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SajiloSlider ignores input when disabled', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 300,
              child: SajiloSlider(
                value: 20,
                min: 0,
                max: 100,
                onChanged: null,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(SajiloSlider));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
