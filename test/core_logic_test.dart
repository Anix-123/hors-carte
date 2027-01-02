import 'package:flutter_test/flutter_test.dart';
import 'package:hors_carte/models/offline_zone.dart';
import 'package:hors_carte/utils/geo_utils.dart';
import 'package:hors_carte/utils/tile_math.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

void main() {
  group('TileMath.countTiles', () {
    test('le monde entier à z0 à z2 donne 1 + 4 + 16 tuiles', () {
      final world = ml.LatLngBounds(
        southwest: const ml.LatLng(-85.0511, -179.9999),
        northeast: const ml.LatLng(85.0511, 179.9999),
      );
      expect(TileMath.countTiles(world, minZoom: 0, maxZoom: 2), 21);
    });

    test('une petite zone autour de Paris reste sous la limite', () {
      final paris = ml.LatLngBounds(
        southwest: const ml.LatLng(48.84, 2.31),
        northeast: const ml.LatLng(48.88, 2.38),
      );
      final tiles = TileMath.countTiles(paris, minZoom: 11, maxZoom: 15);
      expect(tiles, greaterThan(0));
      expect(TileMath.withinLimits(tiles), isTrue);
    });

    test('le nombre de tuiles augmente avec le zoom maximal', () {
      final zone = ml.LatLngBounds(
        southwest: const ml.LatLng(48.84, 2.31),
        northeast: const ml.LatLng(48.88, 2.38),
      );
      final upTo14 = TileMath.countTiles(zone, minZoom: 11, maxZoom: 14);
      final upTo16 = TileMath.countTiles(zone, minZoom: 11, maxZoom: 16);
      expect(upTo16, greaterThan(upTo14));
    });

    test('une zone mondiale dépasse largement la limite', () {
      final world = ml.LatLngBounds(
        southwest: const ml.LatLng(-80, -179),
        northeast: const ml.LatLng(80, 179),
      );
      final tiles = TileMath.countTiles(world, minZoom: 12, maxZoom: 17);
      expect(tiles, greaterThan(TileMath.maxTilesPerDownload));
      expect(TileMath.withinLimits(tiles), isFalse);
    });

    test('le plafond de 3 000 tuiles et 50 Mo est respecté', () {
      expect(TileMath.withinLimits(3000), isTrue);
      expect(TileMath.withinLimits(3001), isFalse);
      expect(TileMath.estimateBytes(3000), lessThanOrEqualTo(TileMath.maxBytesPerDownload));
    });
  });

  group('TileMath.helpers', () {
    test('zooms recommandés', () {
      expect(TileMath.recommendedMinZoom(16), 12);
      expect(TileMath.recommendedMaxZoom(12.8), 15);
      expect(TileMath.recommendedMaxZoom(16.2), 17);
      expect(TileMath.recommendedMaxZoom(null), 15);
    });

    test('formats lisibles', () {
      expect(TileMath.formatBytes(512 * 1024), '512 Ko');
      expect(TileMath.formatBytes(4.25 * 1024 * 1024), '4,3 Mo');
      expect(TileMath.formatBytes(12 * 1024 * 1024), '12 Mo');
      expect(TileMath.formatCount(3000), '3\u202F000');
    });
  });

  group('GeoUtils', () {
    test('coordonnées décimales et cardinales', () {
      expect(formatLatitude(48.85661), '48.85661° N');
      expect(formatLatitude(-33.8688), '33.86880° S');
      expect(formatLongitude(2.35222), '2.35222° E');
      expect(formatLongitude(-4.486), '4.48600° O');
    });

    test('degrés, minutes, secondes', () {
      expect(formatDms(48.8566, latitude: true), '48° 51′ 23,8″ N');
      expect(formatDms(-2.3522, latitude: false), '2° 21′ 07,9″ O');
    });

    test('cap cardinal', () {
      expect(cardinalFromHeading(0), 'N');
      expect(cardinalFromHeading(45), 'NE');
      expect(cardinalFromHeading(90), 'E');
      expect(cardinalFromHeading(180), 'S');
      expect(cardinalFromHeading(270), 'O');
      expect(cardinalFromHeading(-45), 'NO');
    });

    test('distance Paris–Lyon', () {
      final paris = const ml.LatLng(48.8566, 2.3522);
      final lyon = const ml.LatLng(45.7640, 4.8357);
      expect(haversineMeters(paris, lyon), closeTo(392000, 3000));
    });

    test('cercle de précision GeoJSON fermé', () {
      final feature = accuracyFeature(const ml.LatLng(48.8566, 2.3522), 25);
      final geometry = feature['geometry'] as Map<String, dynamic>;
      final ring = (geometry['coordinates'] as List).first as List;
      expect(ring.length, 65);
      expect(ring.first, ring.last);
    });
  });

  group('OfflineZone', () {
    test('nom de repli et état incomplet sans statut', () {
      final region = ml.OfflineRegion(
        id: 7,
        definition: ml.OfflineRegionDefinition(
          bounds: ml.LatLngBounds(
            southwest: const ml.LatLng(48.8, 2.3),
            northeast: const ml.LatLng(48.9, 2.4),
          ),
          mapStyleUrl: 'https://tiles.openfreemap.org/styles/liberty',
          minZoom: 11,
          maxZoom: 15,
        ),
        metadata: const {},
      );
      final zone = OfflineZone.fromRegion(region, null);
      expect(zone.name, 'Zone 7');
      expect(zone.health, ZoneHealth.incomplete);
      expect(zone.statusKnown, isFalse);
    });
  });
}
