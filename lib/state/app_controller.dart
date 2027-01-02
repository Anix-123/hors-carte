import 'dart:async';
import 'dart:math' as math;

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../app_config.dart';
import '../models/download_task.dart';
import '../models/offline_zone.dart';
import '../services/location_service.dart';
import '../services/offline_service.dart';
import '../utils/geo_utils.dart';
import '../utils/tile_math.dart';

enum LocationStatus {
  idle,
  requesting,
  locating,
  tracking,
  denied,
  deniedForever,
  serviceDisabled,
  error,
}

/// État partagé de l'application : carte, position, zones et téléchargements.
class AppController extends ChangeNotifier {
  AppController({
    OfflineService? offlineService,
    LocationGateway? locationGateway,
    Connectivity? connectivity,
  }) : _offline = offlineService ?? const OfflineService(),
       _location = locationGateway ?? const GeolocatorLocationGateway(),
       _connectivity = connectivity ?? Connectivity();

  final OfflineService _offline;
  final LocationGateway _location;
  final Connectivity _connectivity;

  final StreamController<String> _messages =
      StreamController<String>.broadcast();
  Stream<String> get messages => _messages.stream;

  bool _disposed = false;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _emit(String message) {
    if (!_messages.isClosed) _messages.add(message);
  }

  // ---------------------------------------------------------------------------
  // Cycle de vie
  // ---------------------------------------------------------------------------

  Future<void> init() async {
    unawaited(_listenConnectivity());
    await refreshZones();
  }

  @override
  void dispose() {
    _disposed = true;
    _connectivitySub?.cancel();
    _positionSub?.cancel();
    _firstFixTimer?.cancel();
    _pollTimer?.cancel();
    _messages.close();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Navigation et réseau
  // ---------------------------------------------------------------------------

  int _tab = 0;
  int get tab => _tab;

  void setTab(int index) {
    if (index == _tab) return;
    _tab = index;
    _selectingZone = false;
    if (_sheetOpen) _closeSheetInternal(notify: false);
    _notify();
  }

  bool _isOnline = true;
  bool get isOnline => _isOnline;
  bool _connectivityKnown = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  Future<void> _listenConnectivity() async {
    try {
      final current = await _connectivity.checkConnectivity();
      _applyConnectivity(current);
      _connectivitySub = _connectivity.onConnectivityChanged.listen(
        _applyConnectivity,
        onError: (_) {},
      );
    } catch (_) {
      // En cas d'erreur, on reste optimiste et la carte gère son cache.
    }
  }

  void _applyConnectivity(List<ConnectivityResult> results) {
    final online = results.isNotEmpty &&
        results.any((result) => result != ConnectivityResult.none);
    final changed = _connectivityKnown;
    _connectivityKnown = true;
    if (!changed && online == _isOnline) {
      _isOnline = online;
      return;
    }
    if (online == _isOnline) return;
    _isOnline = online;
    if (changed) {
      _emit(
        online
            ? 'Connexion rétablie.'
            : 'Mode hors ligne : vos zones téléchargées restent disponibles.',
      );
    }
    _notify();
  }

  // ---------------------------------------------------------------------------
  // Zones hors ligne
  // ---------------------------------------------------------------------------

  List<OfflineZone> _zones = const [];
  List<OfflineZone> get zones => _zones;
  bool _zonesLoading = false;
  bool get zonesLoading => _zonesLoading;
  String? _zonesError;
  String? get zonesError => _zonesError;
  int _zonesRequestId = 0;

  int get totalZoneBytes =>
      _zones.fold<int>(0, (total, zone) => total + zone.bytes);

  Future<void> refreshZones() async {
    final requestId = ++_zonesRequestId;
    _zonesLoading = true;
    _zonesError = null;
    _notify();
    try {
      final regions = await _offline.listRegions();
      final zones = <OfflineZone>[];
      for (final region in regions) {
        final status = await _offline.regionStatus(region.id);
        zones.add(OfflineZone.fromRegion(region, status));
      }
      if (requestId != _zonesRequestId) return;
      zones.sort((a, b) {
        final left = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        final right = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
        return right.compareTo(left);
      });
      _zones = zones;
    } catch (_) {
      if (requestId != _zonesRequestId) return;
      _zonesError = 'Impossible de lire les zones enregistrées.';
    } finally {
      if (requestId == _zonesRequestId) {
        _zonesLoading = false;
        _notify();
      }
    }
  }

  Future<void> deleteZone(OfflineZone zone) async {
    try {
      await _offline.deleteRegion(zone.id);
      if (_download?.regionId == zone.id) {
        _stopPolling();
        _download = null;
        _closeSheetInternal(notify: false);
      }
      _zones = _zones.where((item) => item.id != zone.id).toList();
      _notify();
      _emit('« ${zone.name} » supprimée.');
      await refreshZones();
    } catch (_) {
      _emit('Suppression impossible. Réessayez.');
    }
  }

  // ---------------------------------------------------------------------------
  // Carte
  // ---------------------------------------------------------------------------

  ml.MapLibreMapController? _mapController;
  bool _styleReady = false;
  bool get styleReady => _styleReady;
  bool _layersReady = false;
  static const String _userSource = 'hors-carte-position';
  static const String _accuracySource = 'hors-carte-precision';

  double? _currentZoom;
  double? get currentZoom => _currentZoom;
  ml.LatLng? _mapCenter;
  ml.LatLng? get mapCenter => _mapCenter;
  bool _followingUser = false;
  bool get followingUser => _followingUser;

  void onMapCreated(ml.MapLibreMapController controller) {
    _mapController = controller;
    _styleReady = false;
    _layersReady = false;
    final camera = controller.cameraPosition;
    _currentZoom = camera?.zoom ?? AppConfig.initialZoom;
    _mapCenter = camera?.target ??
        const ml.LatLng(
          AppConfig.initialLatitude,
          AppConfig.initialLongitude,
        );
    _notify();
  }

  Future<void> onStyleLoaded() async {
    _styleReady = true;
    _layersReady = false;
    await _ensureUserLayers();
    await _updateUserLayers();
    _notify();
  }

  Future<void> onCameraIdle() async {
    final controller = _mapController;
    if (controller == null) return;
    final camera = controller.cameraPosition;
    if (camera != null) {
      _currentZoom = camera.zoom;
      _mapCenter = camera.target;
    }
    try {
      await controller.getVisibleRegion();
    } catch (_) {
      // La région visible sera recalculée au prochain mouvement.
    }
  }

  Future<void> zoomBy(double delta) async {
    final controller = _mapController;
    if (controller == null) return;
    try {
      await controller.animateCamera(ml.CameraUpdate.zoomBy(delta));
    } catch (_) {
      // Carte indisponible : rien à faire.
    }
  }

  Future<void> showZoneOnMap(OfflineZone zone) async {
    _tab = 0;
    _selectingZone = false;
    if (!(_download?.isActive ?? false)) _download = null;
    _closeSheetInternal(notify: false);
    _notify();

    final controller = _mapController;
    if (controller == null) return;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    try {
      await controller.animateCamera(
        ml.CameraUpdate.newLatLngBounds(
          zone.bounds,
          left: 36,
          top: 130,
          right: 36,
          bottom: 310,
        ),
      );
    } catch (_) {
      final center = ml.LatLng(
        (zone.bounds.southwest.latitude + zone.bounds.northeast.latitude) / 2,
        (zone.bounds.southwest.longitude + zone.bounds.northeast.longitude) / 2,
      );
      try {
        await controller.animateCamera(
          ml.CameraUpdate.newLatLngZoom(center, 14),
        );
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------------------
  // Position GPS
  // ---------------------------------------------------------------------------

  LocationStatus _locationStatus = LocationStatus.idle;
  LocationStatus get locationStatus => _locationStatus;
  Position? _position;
  Position? get position => _position;
  String? _locationError;
  String? get locationError => _locationError;
  StreamSubscription<Position>? _positionSub;
  Timer? _firstFixTimer;
  bool _signalWarningShown = false;

  bool get hasPosition => _position != null;

  Future<void> locate() async {
    if (_locationStatus == LocationStatus.requesting ||
        _locationStatus == LocationStatus.locating) {
      return;
    }
    _firstFixTimer?.cancel();
    _locationError = null;
    _signalWarningShown = false;
    _locationStatus = LocationStatus.requesting;
    _notify();

    try {
      final enabled = await _location.isServiceEnabled();
      if (!enabled) {
        _locationStatus = LocationStatus.serviceDisabled;
        _notify();
        return;
      }

      var permission = await _location.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await _location.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _locationStatus = LocationStatus.denied;
        _notify();
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _locationStatus = LocationStatus.deniedForever;
        _notify();
        return;
      }
      if (permission == LocationPermission.unableToDetermine) {
        _locationError =
            'Impossible de vérifier l’autorisation de localisation.';
        _locationStatus = LocationStatus.error;
        _notify();
        return;
      }

      _locationStatus = LocationStatus.locating;
      _notify();

      await _positionSub?.cancel();
      _positionSub = _location.positionStream().listen(
        _onPosition,
        onError: (Object error) {
          _firstFixTimer?.cancel();
          if (_position != null) {
            // Une erreur passagère ne doit pas effacer une position connue.
            _locationError =
                'Signal GPS momentanément perdu. Dernière position conservée.';
            if (!_signalWarningShown) {
              _signalWarningShown = true;
              _emit(
                'Signal GPS momentanément perdu. Dernière position conservée.',
              );
            }
            return;
          }
          _locationError =
              'La localisation a échoué. Vérifiez le GPS puis réessayez.';
          _locationStatus = LocationStatus.error;
          _notify();
        },
      );
      _firstFixTimer = Timer(const Duration(seconds: 25), () {
        if (_locationStatus != LocationStatus.locating) return;
        _locationError =
            'Aucun signal GPS reçu. Placez-vous à l’extérieur puis réessayez.';
        _locationStatus = LocationStatus.error;
        _positionSub?.cancel();
        _positionSub = null;
        _notify();
      });
    } catch (_) {
      _firstFixTimer?.cancel();
      _locationError =
          'Impossible d’accéder au GPS. Vérifiez les autorisations puis réessayez.';
      _locationStatus = LocationStatus.error;
      _notify();
    }
  }

  void _onPosition(Position position) {
    if (_disposed) return;
    _firstFixTimer?.cancel();
    final wasFirstFix = _position == null;
    if (_signalWarningShown) {
      _signalWarningShown = false;
      _emit('Signal GPS rétabli.');
    }
    _position = position;
    _locationStatus = LocationStatus.tracking;
    _locationError = null;
    unawaited(_updateUserLayers());
    if (wasFirstFix) {
      _followingUser = true;
      unawaited(
        _moveToUser(
          math.max(_currentZoom ?? AppConfig.initialZoom, AppConfig.defaultLocationZoom),
        ),
      );
    }
    _notify();
  }

  /// Décale le centre vers le sud pour que le point GPS apparaisse au-dessus
  /// de la carte de position, dans la partie visible de la carte.
  static const double _userFocusLiftPixels = 128;

  double _latitudeLift(double latitude, double zoom, double pixels) {
    // La caméra MapLibre utilise des tuiles de 512 px : un niveau de zoom
    // correspond à 2^(zoom + 1) tuiles de 256 px.
    final metersPerPixel = 156543.03392 *
        math.cos(latitude * math.pi / 180) /
        math.pow(2, zoom + 1);
    return pixels * metersPerPixel / 111320.0;
  }

  Future<void> _moveToUser(double zoom) async {
    final controller = _mapController;
    final position = _position;
    if (controller == null || position == null) return;
    final targetLatitude = (position.latitude -
            _latitudeLift(position.latitude, zoom, _userFocusLiftPixels))
        .clamp(-85.0, 85.0);
    try {
      await controller.animateCamera(
        ml.CameraUpdate.newLatLngZoom(
          ml.LatLng(targetLatitude, position.longitude),
          zoom,
        ),
      );
    } catch (_) {}
  }

  Future<void> recenterOnUser() async {
    if (_position == null) {
      await locate();
      return;
    }
    _followingUser = true;
    _notify();
    final zoom = math.max(_currentZoom ?? AppConfig.defaultLocationZoom, 15.5);
    await _moveToUser(zoom);
  }

  Future<void> openLocationSettings() async {
    try {
      if (_locationStatus == LocationStatus.deniedForever) {
        await _location.openAppSettings();
      } else {
        await _location.openLocationSettings();
      }
    } catch (_) {
      _emit('Ouvrez les réglages de votre appareil pour autoriser la position.');
    }
  }

  Future<void> _ensureUserLayers() async {
    final controller = _mapController;
    if (controller == null || _layersReady) return;
    final empty = featureCollection(const []);
    try {
      await controller.addGeoJsonSource(_accuracySource, empty);
      await controller.addFillLayer(
        _accuracySource,
        'hors-carte-precision-fond',
        const ml.FillLayerProperties(
          fillColor: '#2B7FFF',
          fillOpacity: 0.12,
        ),
        enableInteraction: false,
      );
      await controller.addLineLayer(
        _accuracySource,
        'hors-carte-precision-contour',
        const ml.LineLayerProperties(
          lineColor: '#2B7FFF',
          lineOpacity: 0.32,
          lineWidth: 1,
        ),
        enableInteraction: false,
      );
      await controller.addGeoJsonSource(_userSource, empty);
      await controller.addCircleLayer(
        _userSource,
        'hors-carte-position-halo',
        const ml.CircleLayerProperties(
          circleColor: '#2B7FFF',
          circleOpacity: 0.16,
          circleRadius: 21,
          circleStrokeColor: '#FFFFFF',
          circleStrokeOpacity: 0.4,
          circleStrokeWidth: 1.5,
        ),
        enableInteraction: false,
      );
      await controller.addCircleLayer(
        _userSource,
        'hors-carte-position-point',
        const ml.CircleLayerProperties(
          circleColor: '#1F6FEB',
          circleOpacity: 1,
          circleRadius: 7,
          circleStrokeColor: '#FFFFFF',
          circleStrokeWidth: 3,
        ),
        enableInteraction: false,
      );
      _layersReady = true;
    } catch (_) {
      _layersReady = false;
    }
  }

  Future<void> _updateUserLayers() async {
    final controller = _mapController;
    final position = _position;
    if (controller == null || !_styleReady || position == null) return;
    if (!_layersReady) await _ensureUserLayers();
    if (!_layersReady) return;

    final center = ml.LatLng(position.latitude, position.longitude);
    final accuracy = featureCollection([
      accuracyFeature(center, position.accuracy),
    ]);
    final point = featureCollection([pointFeature(center)]);
    try {
      await controller.setGeoJsonSource(_accuracySource, accuracy);
      await controller.setGeoJsonSource(_userSource, point);
    } catch (_) {
      // Le style a peut-être été rechargé : on recrée les calques.
      _layersReady = false;
      await _ensureUserLayers();
      if (!_layersReady) return;
      try {
        await controller.setGeoJsonSource(_accuracySource, accuracy);
        await controller.setGeoJsonSource(_userSource, point);
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------------------
  // Sélection de zone
  // ---------------------------------------------------------------------------

  bool _selectingZone = false;
  bool get selectingZone => _selectingZone;
  ml.LatLngBounds? _selectionBounds;
  ml.LatLngBounds? get selectionBounds => _selectionBounds;

  void startZoneSelection() {
    if (_download?.isActive ?? false) {
      _emit('Un téléchargement est déjà en cours. Attendez la fin ou annulez-le.');
      return;
    }
    _tab = 0;
    _closeSheetInternal(notify: false);
    _download = null;
    _selectionBounds = null;
    _selectingZone = true;
    _notify();
  }

  void cancelZoneSelection() {
    _selectingZone = false;
    _selectionBounds = null;
    _notify();
  }

  void updateSelectionBounds(ml.LatLngBounds? bounds) {
    if (!_selectingZone) return;
    _selectionBounds = bounds;
    _notify();
  }

  void chooseSelectedZone() {
    if (_selectionBounds == null) {
      _emit('La carte n’est pas encore prête. Patientez un instant.');
      return;
    }
    _selectingZone = false;
    _download = null;
    _downloadMaxZoom = TileMath.recommendedMaxZoom(_currentZoom);
    _sheetOpen = true;
    _notify();
  }

  // ---------------------------------------------------------------------------
  // Feuille de téléchargement
  // ---------------------------------------------------------------------------

  bool _sheetOpen = false;
  bool get sheetOpen => _sheetOpen;
  DownloadTask? _download;
  DownloadTask? get download => _download;
  int _downloadMaxZoom = 15;
  int get downloadMaxZoom => _downloadMaxZoom;
  int get downloadMinZoom => TileMath.recommendedMinZoom(_downloadMaxZoom);
  Timer? _pollTimer;

  bool get hasBackgroundDownload =>
      (_download?.isActive ?? false) && !_sheetOpen;

  int get selectionTileCount {
    final bounds = _selectionBounds;
    if (bounds == null) return 0;
    return TileMath.countTiles(
      bounds,
      minZoom: downloadMinZoom,
      maxZoom: _downloadMaxZoom,
    );
  }

  int get selectionEstimatedBytes => TileMath.estimateBytes(selectionTileCount);

  bool get selectionWithinLimits => TileMath.withinLimits(selectionTileCount);

  bool get canStartDownload =>
      !kIsWeb &&
      _isOnline &&
      _selectionBounds != null &&
      selectionWithinLimits &&
      !(_download?.isActive ?? false);

  String defaultZoneName() {
    var index = _zones.length + 1;
    while (_zones.any((zone) => zone.name == 'Zone $index')) {
      index++;
    }
    return 'Zone $index';
  }

  void setDownloadMaxZoom(int zoom) {
    final next = zoom.clamp(
      AppConfig.minDownloadZoom,
      AppConfig.maxDownloadZoom,
    );
    if (next == _downloadMaxZoom) return;
    _downloadMaxZoom = next;
    _notify();
  }

  void openDownloadSheet() {
    if (_download == null) return;
    _sheetOpen = true;
    _notify();
  }

  void closeSheet() {
    _closeSheetInternal(notify: true);
  }

  void _closeSheetInternal({required bool notify}) {
    if (!_sheetOpen) return;
    _sheetOpen = false;
    final task = _download;
    if (task != null && !task.isActive) _download = null;
    if (notify) _notify();
  }

  Future<void> startDownload(String rawName) async {
    final bounds = _selectionBounds;
    if (bounds == null) return;
    if (kIsWeb) {
      _emit('Le téléchargement hors ligne est disponible sur Android et iOS.');
      return;
    }
    if (!_isOnline) {
      _emit('Connexion requise pour télécharger une zone.');
      return;
    }
    if (_download?.isActive ?? false) {
      _emit('Un téléchargement est déjà en cours.');
      return;
    }

    final tiles = selectionTileCount;
    if (!TileMath.withinLimits(tiles)) {
      _emit('Cette zone dépasse la limite de 3 000 tuiles ou 50 Mo.');
      return;
    }

    final trimmed = rawName.trim();
    final name = trimmed.isEmpty ? defaultZoneName() : trimmed;
    final task = DownloadTask(
      name: name,
      bounds: bounds,
      minZoom: downloadMinZoom,
      maxZoom: _downloadMaxZoom,
      plannedTiles: tiles,
      phase: DownloadPhase.preparing,
    );
    _download = task;
    _sheetOpen = true;
    _notify();

    final definition = ml.OfflineRegionDefinition(
      bounds: bounds,
      mapStyleUrl: AppConfig.mapStyleUrl,
      minZoom: task.minZoom.toDouble(),
      maxZoom: task.maxZoom.toDouble(),
      includeIdeographs: false,
    );

    try {
      final region = await _offline.downloadRegion(
        definition: definition,
        metadata: {
          'name': name,
          'createdAt': DateTime.now().toIso8601String(),
          'style': AppConfig.mapStyleUrl,
        },
        onEvent: _handleDownloadEvent,
      );
      if (!identical(_download, task)) {
        // Téléchargement annulé avant la création de la région.
        try {
          await _offline.deleteRegion(region.id);
        } catch (_) {}
        return;
      }
      task.regionId = region.id;
      if (task.phase == DownloadPhase.preparing) {
        task.phase = DownloadPhase.downloading;
      }
      if (task.pauseRequested && task.phase != DownloadPhase.success) {
        task.pauseRequested = false;
        await _offline.pauseRegion(region.id);
        task.phase = DownloadPhase.paused;
      }
      _notify();
    } on PlatformException catch (error) {
      _failDownload(task, _downloadErrorMessage(error.code));
    } catch (_) {
      _failDownload(
        task,
        'Impossible de démarrer le téléchargement. Vérifiez votre connexion.',
      );
    }
  }

  void _handleDownloadEvent(ml.DownloadRegionStatus event) {
    final task = _download;
    if (task == null) return;

    if (event is ml.InProgress) {
      if (task.phase == DownloadPhase.paused || task.phase == DownloadPhase.success) {
        return;
      }
      task.phase = DownloadPhase.downloading;
      _applyProgress(
        task,
        progress: event.requiredResourceCount > 0
            ? event.completedResourceCount / event.requiredResourceCount
            : event.progress / 100,
        completed: event.completedResourceCount,
        required: event.requiredResourceCount,
        bytes: event.completedResourceSize,
      );
      _notify();
    } else if (event is ml.Success) {
      _markSuccess(task);
    } else if (event is ml.Error) {
      if (event.cause.code == 'REGION_DELETED' && task.phase == DownloadPhase.paused) {
        return;
      }
      _failDownload(task, _downloadErrorMessage(event.cause.code));
    }
  }

  void _applyProgress(
    DownloadTask task, {
    required double progress,
    required int completed,
    required int required,
    required int bytes,
  }) {
    task.progress = progress.clamp(0.0, 1.0).toDouble();
    task.completedResources = completed;
    task.requiredResources = required;
    task.bytes = bytes;
  }

  void _markSuccess(DownloadTask task) {
    if (task.phase == DownloadPhase.success) return;
    _stopPolling();
    task.phase = DownloadPhase.success;
    task.progress = 1;
    task.pauseRequested = false;
    if (task.requiredResources > 0) {
      task.completedResources = task.requiredResources;
    }
    _notify();
    unawaited(_completeDownload(task));
  }

  Future<void> _completeDownload(DownloadTask task) async {
    await refreshZones();
    if (_disposed) return;
    if (!identical(_download, task)) return;

    final matching = _zones.where((zone) => zone.id == task.regionId);
    if (matching.isNotEmpty) task.bytes = matching.first.bytes;

    if (!_sheetOpen) {
      _download = null;
      _notify();
      _emit('« ${task.name} » est prête hors ligne.');
    } else {
      _notify();
    }
  }

  void _failDownload(DownloadTask task, String message) {
    if (!identical(_download, task)) return;
    _stopPolling();
    task.phase = DownloadPhase.failed;
    task.errorMessage = message;
    task.pauseRequested = false;
    final wasBackground = !_sheetOpen;
    if (wasBackground) _download = null;
    _notify();
    _emit(wasBackground ? 'Téléchargement échoué : $message' : message);
  }

  String _downloadErrorMessage(String code) {
    return switch (code) {
      'TILE_COUNT_LIMIT_EXCEEDED' =>
        'La zone dépasse la limite de 3 000 tuiles.',
      'REGION_DELETED' => 'Le téléchargement a été annulé.',
      'REGION_REPLACED' =>
        'Cette zone a été remplacée par un téléchargement plus récent.',
      'INVALID_REGION_DEFINITION' =>
        'La zone sélectionnée n’est pas valide. Recadrez-la puis réessayez.',
      'OFFLINE_DATABASE_ERROR' =>
        'Le stockage hors ligne est indisponible sur cet appareil.',
      _ =>
        'Le téléchargement a échoué. Vérifiez votre connexion puis réessayez.',
    };
  }

  Future<void> pauseDownload() async {
    final task = _download;
    if (task == null || task.phase != DownloadPhase.downloading) return;
    final id = task.regionId;
    if (id == null) {
      task.pauseRequested = true;
      task.phase = DownloadPhase.paused;
      _notify();
      return;
    }
    _stopPolling();
    try {
      await _offline.pauseRegion(id);
      task.phase = DownloadPhase.paused;
      _notify();
    } catch (_) {
      _emit('Mise en pause impossible. Le téléchargement continue.');
    }
  }

  Future<void> resumeDownload() async {
    final task = _download;
    final id = task?.regionId;
    if (task == null || id == null || task.phase != DownloadPhase.paused) return;
    task.pauseRequested = false;
    task.phase = DownloadPhase.downloading;
    _notify();
    try {
      await _offline.resumeRegion(id);
      _startPolling(id);
    } catch (_) {
      _failDownload(task, 'Impossible de reprendre le téléchargement.');
    }
  }

  void _startPolling(int regionId) {
    _stopPolling();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 700), (_) async {
      final task = _download;
      if (task == null ||
          task.regionId != regionId ||
          task.phase != DownloadPhase.downloading) {
        _stopPolling();
        return;
      }
      final status = await _offline.regionStatus(regionId);
      if (status == null ||
          !identical(_download, task) ||
          task.phase != DownloadPhase.downloading) {
        return;
      }
      _applyProgress(
        task,
        progress: status.requiredResourceCount > 0
            ? status.completedResourceCount / status.requiredResourceCount
            : status.downloadProgress / 100,
        completed: status.completedResourceCount,
        required: status.requiredResourceCount,
        bytes: status.completedResourceSize,
      );
      if (status.isComplete) {
        _markSuccess(task);
      } else {
        _notify();
      }
    });
  }

  void _stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<void> cancelDownload() async {
    final task = _download;
    if (task == null) return;
    _stopPolling();
    _download = null;
    _closeSheetInternal(notify: false);
    _notify();
    if (!kIsWeb && task.regionId != null) {
      try {
        await _offline.deleteRegion(task.regionId!);
      } catch (_) {}
    }
    _emit('Téléchargement annulé.');
    await refreshZones();
  }

  Future<void> retryDownload() async {
    final task = _download;
    if (task == null) return;
    final name = task.name;
    _download = null;
    await startDownload(name);
  }

  void dismissFinishedDownload() {
    final task = _download;
    if (task != null && task.isActive) {
      closeSheet();
      return;
    }
    _download = null;
    _closeSheetInternal(notify: false);
    _notify();
  }
}
