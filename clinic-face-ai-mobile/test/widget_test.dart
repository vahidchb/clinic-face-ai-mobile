import 'dart:typed_data';

import 'package:clinic_face_ai_mobile/widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img_pkg;

/// Smoke test for the before/after compare slider:
/// renders, shows both mode tags, and switches to "after only".
void main() {
  Uint8List tinyPng(int r, int g, int b) {
    final img = img_pkg.Image(width: 20, height: 10);
    img_pkg.fill(img, color: img_pkg.ColorRgb8(r, g, b));
    return Uint8List.fromList(img_pkg.encodePng(img));
  }

  testWidgets('CompareSlider shows قبل/بعد and switches modes', (tester) async {
    final before = tinyPng(200, 180, 250);
    final after = tinyPng(120, 100, 220);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CompareSlider(
            beforeBytes: before,
            afterBytes: after,
            aspectRatio: 2,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('قبل'), findsOneWidget);
    expect(find.text('بعد'), findsOneWidget);
    expect(find.text('نصف‌نصف'), findsOneWidget);

    // Switch to "after only" — the pill becomes selected, no crash.
    await tester.tap(find.text('فقط بعد'));
    await tester.pump();
    expect(find.text('فقط بعد'), findsOneWidget);
  });
}
