import 'package:flutter/foundation.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../app_config.dart';
import '../utils/tile_math.dart';

/// Accès au stockage hors ligne natif de MapLibre.
///
/// Le Web n'a pas d'API de régions hors ligne : toutes les méthodes sont
/// neutres ou lèvent [UnsupportedError] sur cette plateforme.
class OfflineService {
  const OfflineService();

  Future<void> configure() async {
    if (kIsWeb) return;
    try {
      await ml.setHttpHeaders({'User-Agent': AppConfig.tileUserAgent});
    } catch (_) {
      // Certaines versions natives réservent l'en-tête User-Agent.
    }
    try {
      await ml.setOfflineTileCountLimit(TileMath.maxTilesPerDownload);
    } catch (_) {
      // La limite est aussi vérifiée avant chaque téléchargement.
    }
    try {
      await ml.setOfflineMaxConcurrentRequests(
        maxRequests: 4,
        maxRequestsPerHost: 4,
      );
    } catch (_) {
      // Les réglages par défaut restent conformes.
    }
    try {
      await ml.setMaximumAmbientCacheSize(AppConfig.ambientCacheBytes);
    } catch (_) {
      // Cache de navigation facultatif.
    }
  }

  Future<List<ml.OfflineRegion>> listRegions() async {
    if (kIsWeb) return const [];
    return ml.getListOfRegions();
  }

  Future<ml.OfflineRegionStatus?> regionStatus(int id) async {
    if (kIsWeb) return null;
    try {
      return await ml.getOfflineRegionStatus(id);
    } catch (_) {
      return null;
    }
  }

  Future<ml.OfflineRegion> downloadRegion({
    required ml.OfflineRegionDefinition definition,
    required Map<String, dynamic> metadata,
    required void Function(ml.DownloadRegionStatus event) onEvent,
  }) async {
    if (kIsWeb) {
      throw UnsupportedError(
        'Le téléchargement hors ligne est disponible sur Android et iOS.',
      );
    }
    return ml.downloadOfflineRegion(
      definition,
      metadata: metadata,
      onEvent: onEvent,
    );
  }

  Future<void> pauseRegion(int id) async {
    if (kIsWeb) return;
    await ml.pauseOfflineRegionDownload(id);
  }

  Future<void> resumeRegion(int id) async {
    if (kIsWeb) return;
    await ml.resumeOfflineRegionDownload(id);
  }

  Future<void> deleteRegion(int id) async {
    if (kIsWeb) return;
    await ml.deleteOfflineRegion(id);
  }
}
