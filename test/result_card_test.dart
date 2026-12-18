import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plant_doctor_ai/models/analysis_result.dart';
import 'package:plant_doctor_ai/models/leaf_category.dart';
import 'package:plant_doctor_ai/widgets/analysis_widgets.dart';

/// Vrai si chaque mot du texte affiché tient sur une seule ligne.
bool noWordIsSplit(WidgetTester tester, String text) {
  final paragraph = tester.renderObject<RenderParagraph>(find.text(text));
  var start = 0;
  for (final word in text.split(' ')) {
    final boxes = paragraph.getBoxesForSelection(
        TextSelection(baseOffset: start, extentOffset: start + word.length));
    if (boxes.map((b) => b.top).toSet().length > 1) return false;
    start += word.length + 1;
  }
  return true;
}

void main() {
  // Largeur de la carte sur un petit téléphone (360 dp, comme le Galaxy A10s).
  for (final width in [328.0, 280.0]) {
    for (final c in LeafCategory.values) {
      testWidgets('titre « ${c.label} » jamais coupé (largeur $width)',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: ResultHeaderCard(
                    result: AnalysisResult(category: c, score: 0.94)),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(noWordIsSplit(tester, c.label), isTrue,
            reason: 'un mot de « ${c.label} » est coupé en deux lignes');
      });
    }
  }
}
