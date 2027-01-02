import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../utils/tile_math.dart';

/// État d'une zone enregistrée sur l'appareil.
enum ZoneHealth { ready, incomplete }

/// Une zone téléchargée, prête à être utilisée sans réseau.
class OfflineZone {
  const OfflineZone({
    required this.id,
    required this.name,
    required this.bounds,
    required this.minZoom,
    required this.maxZoom,
    required this.createdAt,
    required this.completedResources,
    required this.requiredResources,
    required this.bytes,
    required this.isComplete,
    required this.health,
    required this.statusKnown,
  });

  final int id;
  final String name;
  final ml.LatLngBounds bounds;
  final int minZoom;
  final int maxZoom;
  final DateTime? createdAt;
  final int completedResources;
  final int requiredResources;
  final int bytes;
  final bool isComplete;
  final ZoneHealth health;
  final bool statusKnown;

  factory OfflineZone.fromRegion(
    ml.OfflineRegion region,
    ml.OfflineRegionStatus? status,
  ) {
    final metadata = region.metadata;
    final rawName = metadata['name'];
    final rawCreatedAt = metadata['createdAt'];
    final createdAt = rawCreatedAt is String ? DateTime.tryParse(rawCreatedAt) : null;
    final known = status != null;
    final complete = status?.isComplete ?? false;
    final completed = status?.completedResourceCount ?? 0;
    final required = status?.requiredResourceCount ?? 0;

    return OfflineZone(
      id: region.id,
      name: rawName is String && rawName.trim().isNotEmpty
          ? rawName.trim()
          : 'Zone ${region.id}',
      bounds: region.definition.bounds,
      minZoom: region.definition.minZoom.round(),
      maxZoom: region.definition.maxZoom.round(),
      createdAt: createdAt,
      completedResources: completed,
      requiredResources: required,
      bytes: status?.completedResourceSize ?? 0,
      isComplete: complete,
      health: known && complete ? ZoneHealth.ready : ZoneHealth.incomplete,
      statusKnown: known,
    );
  }

  String get zoomRangeLabel => 'Zooms $minZoom–$maxZoom';

  String get sizeLabel => statusKnown ? TileMath.formatBytes(bytes) : 'Taille inconnue';

  String get progressLabel {
    if (!statusKnown) return 'Vérification impossible';
    if (requiredResources <= 0) return 'En attente';
    final percent = ((completedResources / requiredResources) * 100).clamp(0, 100).round();
    return '$percent % téléchargé';
  }

  String get dateLabel {
    final date = createdAt?.toLocal();
    if (date == null) return 'Date inconnue';
    const months = [
      'janv.',
      'févr.',
      'mars',
      'avr.',
      'mai',
      'juin',
      'juil.',
      'août',
      'sept.',
      'oct.',
      'nov.',
      'déc.',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }
}
