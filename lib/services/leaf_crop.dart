import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Zone « végétale » trouvée dans une photo, en coordonnées de l'image.
class GreenRegion {
  final int x, y, width, height;

  /// Part des pixels de toute l'image qui ont une couleur de feuille.
  final double greenRatio;

  const GreenRegion(this.x, this.y, this.width, this.height, this.greenRatio);

  /// Le même cadre agrandi en carré (autour du même centre, sans sortir de
  /// l'image de [imageWidth] x [imageHeight]). Le modèle redimensionne en
  /// 224x224 sans garder les proportions : un cadre carré évite d'écraser
  /// ou d'étirer la feuille.
  GreenRegion squared(int imageWidth, int imageHeight) {
    final side = math.min(math.max(width, height),
        math.min(imageWidth, imageHeight));
    final cx = x + width / 2, cy = y + height / 2;
    final left = (cx - side / 2).round().clamp(0, imageWidth - side);
    final top = (cy - side / 2).round().clamp(0, imageHeight - side);
    return GreenRegion(left, top, side, side, greenRatio);
  }

  @override
  String toString() =>
      'GreenRegion($x,$y ${width}x$height, ${(greenRatio * 100).round()} %)';
}

/// Un pixel a-t-il une couleur de feuille (vert, vert-jaune, jaune) ?
///
/// Teinte 35°..170° : du jaune (feuille qui jaunit) au vert-bleu.
/// Saturation et luminosité minimales pour écarter le noir, le blanc et
/// le gris (fond de tissu, table, mur).
bool isLeafColor(num r, num g, num b) {
  final rf = r / 255, gf = g / 255, bf = b / 255;
  final maxC = math.max(rf, math.max(gf, bf));
  final minC = math.min(rf, math.min(gf, bf));
  final delta = maxC - minC;
  if (maxC < 0.18) return false; // trop sombre
  if (delta / maxC < 0.18) return false; // trop gris / délavé
  double h;
  if (maxC == rf) {
    h = 60 * (((gf - bf) / delta) % 6);
  } else if (maxC == gf) {
    h = 60 * (((bf - rf) / delta) + 2);
  } else {
    h = 60 * (((rf - gf) / delta) + 4);
  }
  if (h < 0) h += 360;
  return h >= 35 && h <= 170;
}

/// Cherche la zone de la photo qui contient la feuille (pixels verts).
///
/// Travaille sur une version réduite (~160 px) pour rester rapide, puis
/// renvoie le cadre dans les coordonnées de [image]. Le cadre est calculé
/// sur les centiles 3 %–97 % des pixels verts, pour ignorer les pixels
/// isolés du fond, puis agrandi d'une marge.
///
/// Renvoie null s'il n'y a presque pas de vert (moins de [minRatio]).
GreenRegion? findGreenRegion(img.Image image, {double minRatio = 0.04}) {
  const target = 160;
  final scale = math.max(image.width, image.height) / target;
  final small = scale > 1
      ? img.copyResize(image,
          width: (image.width / scale).round(),
          height: (image.height / scale).round(),
          interpolation: img.Interpolation.average)
      : image;

  final xs = <int>[], ys = <int>[];
  for (var y = 0; y < small.height; y++) {
    for (var x = 0; x < small.width; x++) {
      final p = small.getPixel(x, y);
      if (isLeafColor(p.r, p.g, p.b)) {
        xs.add(x);
        ys.add(y);
      }
    }
  }
  final ratio = xs.length / (small.width * small.height);
  if (ratio < minRatio) return null;

  xs.sort();
  ys.sort();
  int pct(List<int> v, double q) => v[((v.length - 1) * q).round()];
  var x0 = pct(xs, 0.03), x1 = pct(xs, 0.97);
  var y0 = pct(ys, 0.03), y1 = pct(ys, 0.97);

  // Marge de 12 % autour de la feuille : ML Kit a besoin d'un peu de contexte.
  final mx = ((x1 - x0 + 1) * 0.12).round(), my = ((y1 - y0 + 1) * 0.12).round();
  x0 = math.max(0, x0 - mx);
  y0 = math.max(0, y0 - my);
  x1 = math.min(small.width - 1, x1 + mx);
  y1 = math.min(small.height - 1, y1 + my);

  final sx = image.width / small.width, sy = image.height / small.height;
  final left = (x0 * sx).floor(), top = (y0 * sy).floor();
  final right = math.min(image.width, ((x1 + 1) * sx).ceil());
  final bottom = math.min(image.height, ((y1 + 1) * sy).ceil());
  return GreenRegion(left, top, right - left, bottom - top, ratio);
}
