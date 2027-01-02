import 'dart:math' as math;

import 'package:maplibre_gl/maplibre_gl.dart' as ml;

/// Calculs de tuiles et limites de téléchargement.
///
/// OpenFreeMap autorise chaque téléchargement hors ligne dans la limite de
/// 3 000 tuiles et de 50 Mo, avec au plus 4 requêtes simultanées.
abstract final class TileMath {
  static const int maxTilesPerDownload = 3000;
  static const int maxBytesPerDownload = 50 * 1024 * 1024;
  static const int estimatedBytesPerTile = 16 * 1024;
  static const int fixedOverheadBytes = 256 * 1024;

  static const double _maxLatitude = 85.05112878;

  static int _tileX(double longitude, int zoom) {
    final n = 1 << zoom;
    final x = ((longitude + 180) / 360 * n).floor();
    return x.clamp(0, n - 1);
  }

  static int _tileY(double latitude, int zoom) {
    final n = 1 << zoom;
    final clamped = latitude.clamp(-_maxLatitude, _maxLatitude);
    final radians = clamped * math.pi / 180;
    final y = ((1 - math.log(math.tan(radians) + 1 / math.cos(radians)) / math.pi) /
            2 *
            n)
        .floor();
    return y.clamp(0, n - 1);
  }

  /// Nombre de tuiles couvrant [bounds] entre [minZoom] et [maxZoom] inclus.
  ///
  /// La longitude peut traverser l'antiméridien. Le calcul s'arrête dès que
  /// le plafond [stopAbove] est dépassé, pour rester rapide sur les grandes
  /// zones.
  static int countTiles(
    ml.LatLngBounds bounds, {
    required int minZoom,
    required int maxZoom,
    int stopAbove = 1000000,
  }) {
    if (maxZoom < minZoom) return 0;

    final west = bounds.southwest.longitude;
    final east = bounds.northeast.longitude;
    final north = bounds.northeast.latitude.clamp(-_maxLatitude, _maxLatitude);
    final south = bounds.southwest.latitude.clamp(-_maxLatitude, _maxLatitude);

    final segments = west <= east
        ? [
            (west, east),
          ]
        : [
            (west, 180.0),
            (-180.0, east),
          ];

    var total = 0;
    for (var zoom = minZoom.clamp(0, 22); zoom <= maxZoom.clamp(0, 22); zoom++) {
      final yMin = _tileY(north, zoom);
      final yMax = _tileY(south - 1e-9, zoom).clamp(yMin, (1 << zoom) - 1);
      var xCount = 0;
      for (final (segmentWest, segmentEast) in segments) {
        final xMin = _tileX(segmentWest, zoom);
        final xMax = _tileX(segmentEast - 1e-9, zoom).clamp(xMin, (1 << zoom) - 1);
        xCount += xMax - xMin + 1;
      }
      total += xCount * (yMax - yMin + 1);
      if (total > stopAbove) return total;
    }
    return total;
  }

  /// Estimation prudente de la taille du paquet hors ligne.
  static int estimateBytes(int tileCount) {
    return tileCount * estimatedBytesPerTile + fixedOverheadBytes;
  }

  static bool withinLimits(int tileCount) {
    return tileCount <= maxTilesPerDownload &&
        estimateBytes(tileCount) <= maxBytesPerDownload;
  }

  /// Zoom minimal utile pour un niveau de détail donné.
  static int recommendedMinZoom(int maxZoom) {
    return math.max(9, maxZoom - 4);
  }

  /// Niveau de détail proposé quand l'utilisateur ouvre le sélecteur.
  static int recommendedMaxZoom(double? mapZoom) {
    if (mapZoom == null) return 15;
    return (mapZoom.round() + 2).clamp(14, 17);
  }

  static String zoomLabel(int zoom) {
    return switch (zoom) {
      12 => 'Vaste région',
      13 => 'Agglomération',
      14 => 'Ville',
      15 => 'Quartiers',
      16 => 'Rues',
      17 => 'Bâtiments',
      _ => 'Niveau $zoom',
    };
  }

  /// Taille lisible : « 512 Ko », « 4,2 Mo », « 1,1 Go ».
  static String formatBytes(num bytes) {
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).round()} Ko';
    }
    if (bytes < 1024 * 1024 * 1024) {
      final mega = bytes / (1024 * 1024);
      return '${mega.toStringAsFixed(mega >= 10 ? 0 : 1).replaceAll('.', ',')} Mo';
    }
    final giga = bytes / (1024 * 1024 * 1024);
    return '${giga.toStringAsFixed(1).replaceAll('.', ',')} Go';
  }

  /// Nombre avec espaces fines insécables pour les milliers.
  static String formatCount(int value) {
    final digits = value.toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) {
        buffer.write('\u202F');
      }
      buffer.write(digits[i]);
    }
    return buffer.toString();
  }
}
