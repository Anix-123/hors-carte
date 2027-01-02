import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../utils/tile_math.dart';

enum DownloadPhase { preparing, downloading, paused, success, failed }

/// Téléchargement en cours ou terminé d'une zone hors ligne.
class DownloadTask {
  DownloadTask({
    required this.name,
    required this.bounds,
    required this.minZoom,
    required this.maxZoom,
    required this.plannedTiles,
    required this.phase,
    this.progress = 0,
    this.completedResources = 0,
    this.requiredResources = 0,
    this.bytes = 0,
    this.regionId,
    this.errorMessage,
    this.pauseRequested = false,
  });

  final String name;
  final ml.LatLngBounds bounds;
  final int minZoom;
  final int maxZoom;
  final int plannedTiles;

  DownloadPhase phase;
  double progress;
  int completedResources;
  int requiredResources;
  int bytes;
  int? regionId;
  String? errorMessage;
  bool pauseRequested;

  bool get isActive =>
      phase == DownloadPhase.preparing ||
      phase == DownloadPhase.downloading ||
      phase == DownloadPhase.paused;

  int get percent => (progress * 100).clamp(0, 100).round();

  String get bytesLabel => TileMath.formatBytes(bytes);

  String get progressDetail {
    if (requiredResources <= 0) return 'Préparation des tuiles…';
    return '${TileMath.formatCount(completedResources)} sur ${TileMath.formatCount(requiredResources)} éléments · $bytesLabel';
  }
}
