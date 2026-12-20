import 'dart:math' as math;

import 'package:image/image.dart' as img;

/// Zone « végétale » trouvée dans une photo, en coordonnées de l'image.
class GreenRegion {
  final int x, y, width, height;

  /// Part des pixels de toute l'image qui ont une couleur de feuille
  /// (du jaune au vert, voir [isLeafColor]).
  final double greenRatio;

  /// Part des pixels de toute l'image qui sont vraiment verts
  /// (voir [isGreenColor]) : sans le jaune, le beige ni le bois.
  final double trueGreenRatio;

  const GreenRegion(this.x, this.y, this.width, this.height, this.greenRatio,
      {this.trueGreenRatio = 0});

  /// Le même cadre agrandi en carré (autour du même centre, sans sortir de
  /// l'image de [imageWidth] x [imageHeight]). Le modèle redimensionne en
  /// 224x224 sans garder les proportions : un cadre carré évite d'écraser
  /// ou d'étirer la feuille.
  GreenRegion squared(int imageWidth, int imageHeight) {
    final side =
        math.min(math.max(width, height), math.min(imageWidth, imageHeight));
    final cx = x + width / 2, cy = y + height / 2;
    final left = (cx - side / 2).round().clamp(0, imageWidth - side);
    final top = (cy - side / 2).round().clamp(0, imageHeight - side);
    return GreenRegion(left, top, side, side, greenRatio,
        trueGreenRatio: trueGreenRatio);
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
///
/// Attention : le beige, le bois, le carton et les objets jaunes sont aussi
/// dans cette plage. Elle sert à trouver OÙ est la feuille, pas à décider
/// si c'en est une (voir [isGreenColor]).
bool isLeafColor(num r, num g, num b) {
  final h = _hue(r, g, b);
  return h != null && h >= 35 && h <= 170;
}

/// Un pixel est-il vraiment vert (teinte 65°..170°) ?
///
/// Plus strict que [isLeafColor] : le jaune (~50°), le beige (~40°) et le
/// bois (~35°) n'en font pas partie. C'est la seule couleur qui permet
/// d'accepter une photo sans l'avis de ML Kit (gros plan de feuille).
bool isGreenColor(num r, num g, num b) {
  final h = _hue(r, g, b);
  return h != null && h >= 65 && h <= 170;
}

/// Teinte (0..360°) d'un pixel, ou null s'il est trop sombre ou trop gris.
double? _hue(num r, num g, num b) {
  final rf = r / 255, gf = g / 255, bf = b / 255;
  final maxC = math.max(rf, math.max(gf, bf));
  final minC = math.min(rf, math.min(gf, bf));
  final delta = maxC - minC;
  if (maxC < 0.18) return null; // trop sombre
  if (delta / maxC < 0.18) return null; // trop gris / délavé
  double h;
  if (maxC == rf) {
    h = 60 * (((gf - bf) / delta) % 6);
  } else if (maxC == gf) {
    h = 60 * (((bf - rf) / delta) + 2);
  } else {
    h = 60 * (((rf - gf) / delta) + 4);
  }
  if (h < 0) h += 360;
  return h;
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
  var trueGreen = 0;
  for (var y = 0; y < small.height; y++) {
    for (var x = 0; x < small.width; x++) {
      final p = small.getPixel(x, y);
      if (isLeafColor(p.r, p.g, p.b)) {
        xs.add(x);
        ys.add(y);
        if (isGreenColor(p.r, p.g, p.b)) trueGreen++;
      }
    }
  }
  final pixels = small.width * small.height;
  final ratio = xs.length / pixels;
  if (ratio < minRatio) return null;

  xs.sort();
  ys.sort();
  int pct(List<int> v, double q) => v[((v.length - 1) * q).round()];
  var x0 = pct(xs, 0.03), x1 = pct(xs, 0.97);
  var y0 = pct(ys, 0.03), y1 = pct(ys, 0.97);

  // Marge de 12 % autour de la feuille : ML Kit a besoin d'un peu de contexte.
  final mx = ((x1 - x0 + 1) * 0.12).round(),
      my = ((y1 - y0 + 1) * 0.12).round();
  x0 = math.max(0, x0 - mx);
  y0 = math.max(0, y0 - my);
  x1 = math.min(small.width - 1, x1 + mx);
  y1 = math.min(small.height - 1, y1 + my);

  final sx = image.width / small.width, sy = image.height / small.height;
  final left = (x0 * sx).floor(), top = (y0 * sy).floor();
  final right = math.min(image.width, ((x1 + 1) * sx).ceil());
  final bottom = math.min(image.height, ((y1 + 1) * sy).ceil());
  return GreenRegion(left, top, right - left, bottom - top, ratio,
      trueGreenRatio: trueGreen / pixels);
}
