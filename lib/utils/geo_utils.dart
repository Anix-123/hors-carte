import 'dart:math' as math;

import 'package:maplibre_gl/maplibre_gl.dart' as ml;

const double _earthRadiusMeters = 6371008.8;

/// Distance en mètres entre deux coordonnées (formule de Haversine).
double haversineMeters(ml.LatLng a, ml.LatLng b) {
  final lat1 = a.latitude * math.pi / 180;
  final lat2 = b.latitude * math.pi / 180;
  final dLat = (b.latitude - a.latitude) * math.pi / 180;
  final dLng = (b.longitude - a.longitude) * math.pi / 180;
  final h = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(lat1) * math.cos(lat2) * math.sin(dLng / 2) * math.sin(dLng / 2);
  return 2 * _earthRadiusMeters * math.asin(math.min(1, math.sqrt(h)));
}

/// Point situé à [distanceMeters] de [origin], dans la direction [bearingDegrees].
ml.LatLng destinationPoint(
  ml.LatLng origin,
  double bearingDegrees,
  double distanceMeters,
) {
  final angular = distanceMeters / _earthRadiusMeters;
  final bearing = bearingDegrees * math.pi / 180;
  final lat1 = origin.latitude * math.pi / 180;
  final lng1 = origin.longitude * math.pi / 180;

  final lat2 = math.asin(
    math.sin(lat1) * math.cos(angular) +
        math.cos(lat1) * math.sin(angular) * math.cos(bearing),
  );
  final lng2 = lng1 +
      math.atan2(
        math.sin(bearing) * math.sin(angular) * math.cos(lat1),
        math.cos(angular) - math.sin(lat1) * math.sin(lat2),
      );
  return ml.LatLng(lat2 * 180 / math.pi, lng2 * 180 / math.pi);
}

/// Latitude affichée avec 5 décimales, par exemple `48.85661° N`.
String formatLatitude(double value) {
  final hemisphere = value >= 0 ? 'N' : 'S';
  return '${value.abs().toStringAsFixed(5)}° $hemisphere';
}

/// Longitude affichée avec 5 décimales, par exemple `2.35222° E`.
String formatLongitude(double value) {
  final hemisphere = value >= 0 ? 'E' : 'O';
  return '${value.abs().toStringAsFixed(5)}° $hemisphere';
}

/// Coordonnées copiables, séparées par une virgule.
String formatPlainCoordinates(double latitude, double longitude) {
  return '${latitude.toStringAsFixed(6)}, ${longitude.toStringAsFixed(6)}';
}

/// Degrés, minutes, secondes. Exemple : `48° 51′ 23,8″ N`.
String formatDms(double value, {required bool latitude}) {
  final absolute = value.abs();
  var tenths = (absolute * 36000).round();
  final degrees = tenths ~/ 36000;
  tenths %= 36000;
  final minutes = tenths ~/ 600;
  tenths %= 600;
  final seconds = tenths / 10;
  final hemisphere = latitude
      ? (value >= 0 ? 'N' : 'S')
      : (value >= 0 ? 'E' : 'O');
  final secondsLabel = seconds
      .toStringAsFixed(1)
      .replaceAll('.', ',')
      .padLeft(4, '0');
  return '$degrees° ${minutes.toString().padLeft(2, '0')}′ $secondsLabel″ $hemisphere';
}

/// Point cardinal correspondant à un cap en degrés.
String cardinalFromHeading(double heading) {
  const directions = ['N', 'NE', 'E', 'SE', 'S', 'SO', 'O', 'NO'];
  final normalized = ((heading % 360) + 360) % 360;
  return directions[((normalized + 22.5) ~/ 45) % 8];
}

/// Polygone GeoJSON représentant le cercle de précision GPS.
Map<String, dynamic> accuracyFeature(ml.LatLng center, double accuracyMeters) {
  final radius = accuracyMeters.clamp(5.0, 5000.0).toDouble();
  final ring = <List<double>>[];
  const segments = 64;
  for (var i = 0; i <= segments; i++) {
    final point = destinationPoint(center, i * 360 / segments, radius);
    ring.add([point.longitude, point.latitude]);
  }
  return {
    'type': 'Feature',
    'properties': <String, dynamic>{},
    'geometry': {
      'type': 'Polygon',
      'coordinates': [ring],
    },
  };
}

/// Point GeoJSON de la position GPS.
Map<String, dynamic> pointFeature(ml.LatLng center) {
  return {
    'type': 'Feature',
    'properties': <String, dynamic>{},
    'geometry': {
      'type': 'Point',
      'coordinates': [center.longitude, center.latitude],
    },
  };
}

Map<String, dynamic> featureCollection(List<Map<String, dynamic>> features) {
  return {'type': 'FeatureCollection', 'features': features};
}

/// Largeur et hauteur approximatives d'une zone, en kilomètres ou en mètres.
String formatExtent(ml.LatLngBounds bounds) {
  final southWest = bounds.southwest;
  final northEast = bounds.northeast;
  final southEast = ml.LatLng(southWest.latitude, northEast.longitude);
  final northWest = ml.LatLng(northEast.latitude, southWest.longitude);
  final width = haversineMeters(southWest, southEast);
  final height = haversineMeters(southWest, northWest);
  return '${_formatDistance(width)} × ${_formatDistance(height)}';
}

String _formatDistance(double meters) {
  if (meters >= 1000) {
    return '${(meters / 1000).toStringAsFixed(meters >= 10000 ? 0 : 1).replaceAll('.', ',')} km';
  }
  return '${meters.round()} m';
}
