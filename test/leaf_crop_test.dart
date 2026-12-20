import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:plant_doctor_ai/services/leaf_crop.dart';

void main() {
  test('vert de feuille : couleur de feuille ET vrai vert', () {
    expect(isLeafColor(60, 140, 50), isTrue);
    expect(isGreenColor(60, 140, 50), isTrue);
  });

  test('bois, carton beige, jaune : couleur de feuille mais pas du vrai vert',
      () {
    for (final (r, g, b) in [
      (200, 160, 100),
      (220, 200, 160),
      (235, 200, 40)
    ]) {
      expect(isLeafColor(r, g, b), isTrue, reason: '($r, $g, $b)');
      expect(isGreenColor(r, g, b), isFalse, reason: '($r, $g, $b)');
    }
  });

  test('une photo en bois n’a presque pas de vrai vert', () {
    final im = img.Image(width: 200, height: 200);
    img.fill(im, color: img.ColorRgb8(200, 160, 100));
    final found = findGreenRegion(im)!;
    expect(found.greenRatio, greaterThan(0.9));
    expect(found.trueGreenRatio, lessThan(0.01));
  });

  test('un gros plan de feuille est presque entièrement vert', () {
    final im = img.Image(width: 200, height: 200);
    img.fill(im, color: img.ColorRgb8(60, 140, 50));
    expect(findGreenRegion(im)!.trueGreenRatio, greaterThan(0.9));
  });
}
