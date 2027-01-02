import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as ml;

import '../app_config.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../utils/geo_utils.dart';
import '../utils/tile_math.dart';
import '../widgets/brand_mark.dart';
import '../widgets/position_card.dart';

/// Écran principal : carte vectorielle, position en direct et sélection de zone.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  ml.MapLibreMapController? _mapController;
  Size _mapSize = Size.zero;
  int _selectionToken = 0;

  Future<void> _handleCameraIdle() async {
    if (!mounted) return;
    final controller = AppScope.read(context);
    await controller.onCameraIdle();
    await _refreshSelectionBounds();
  }

  Future<void> _refreshSelectionBounds() async {
    if (!mounted) return;
    final controller = AppScope.read(context);
    final map = _mapController;
    final size = _mapSize;
    if (!controller.selectingZone || map == null || size.isEmpty) return;

    final token = ++_selectionToken;
    final rect = _selectionRectFor(size);
    try {
      final corners = <ml.LatLng>[];
      for (final point in [
        math.Point<double>(rect.left, rect.top),
        math.Point<double>(rect.right, rect.top),
        math.Point<double>(rect.left, rect.bottom),
        math.Point<double>(rect.right, rect.bottom),
      ]) {
        corners.add(await map.toLatLng(point));
      }
      if (!mounted || token != _selectionToken) return;
      if (!controller.selectingZone) return;

      final latitudes = corners.map((corner) => corner.latitude);
      final longitudes = corners.map((corner) => corner.longitude);
      final south = latitudes.reduce(math.min);
      final north = latitudes.reduce(math.max);
      final west = longitudes.reduce(math.min);
      final east = longitudes.reduce(math.max);
      if (!south.isFinite || !north.isFinite || !west.isFinite || !east.isFinite) {
        return;
      }
      if (north <= south || east <= west) return;
      controller.updateSelectionBounds(
        ml.LatLngBounds(
          southwest: ml.LatLng(south, west),
          northeast: ml.LatLng(north, east),
        ),
      );
    } catch (_) {
      // La carte n'est pas encore prête : une prochaine fin de mouvement réessaiera.
    }
  }

  void _onMapCreated(ml.MapLibreMapController controller) {
    _mapController = controller;
    if (!mounted) return;
    AppScope.read(context).onMapCreated(controller);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshSelectionBounds();
    });
  }

  void _onStyleLoaded() {
    if (!mounted) return;
    AppScope.read(context).onStyleLoaded();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _refreshSelectionBounds();
    });
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        _mapSize = Size(constraints.maxWidth, constraints.maxHeight);
        return Stack(
          children: [
            const Positioned.fill(child: ColoredBox(color: AppColors.sand)),
            Positioned.fill(
              child: ml.MapLibreMap(
                styleString: AppConfig.mapStyleUrl,
                initialCameraPosition: const ml.CameraPosition(
                  target: ml.LatLng(
                    AppConfig.initialLatitude,
                    AppConfig.initialLongitude,
                  ),
                  zoom: AppConfig.initialZoom,
                ),
                foregroundLoadColor: AppColors.sand,
                trackCameraPosition: true,
                compassEnabled: false,
                logoEnabled: false,
                attributionEnabled: false,
                rotateGesturesEnabled: false,
                tiltGesturesEnabled: false,
                minMaxZoomPreference: const ml.MinMaxZoomPreference(3, 19),
                onMapCreated: _onMapCreated,
                onStyleLoadedCallback: _onStyleLoaded,
                onCameraIdle: _handleCameraIdle,
              ),
            ),
            Positioned.fill(
              child: _MapOverlay(
                mapSize: _mapSize,
                onRefreshSelection: _refreshSelectionBounds,
              ),
            ),
          ],
        );
      },
    );
  }
}

Rect _selectionRectFor(Size size) {
  final width = math.min(size.width - 40, 330.0);
  final height = math.min(size.height * 0.32, 270.0);
  return Rect.fromCenter(
    center: Offset(size.width / 2, size.height * 0.37),
    width: math.max(width, 120),
    height: math.max(height, 90),
  );
}

class _MapOverlay extends StatefulWidget {
  const _MapOverlay({
    required this.mapSize,
    required this.onRefreshSelection,
  });

  final Size mapSize;
  final Future<void> Function() onRefreshSelection;

  @override
  State<_MapOverlay> createState() => _MapOverlayState();
}

class _MapOverlayState extends State<_MapOverlay> {
  bool _refreshScheduled = false;

  void _scheduleSelectionRefresh() {
    if (_refreshScheduled) return;
    _refreshScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      try {
        await widget.onRefreshSelection();
      } finally {
        if (mounted) _refreshScheduled = false;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    if (controller.selectingZone &&
        controller.selectionBounds == null &&
        !widget.mapSize.isEmpty) {
      _scheduleSelectionRefresh();
    }

    if (controller.selectingZone) {
      return _buildSelection(context, controller);
    }
    return _buildRegular(context, controller);
  }

  Widget _buildRegular(BuildContext context, AppController controller) {
    final topInset = MediaQuery.paddingOf(context).top;
    final locating = controller.locationStatus == LocationStatus.requesting ||
        controller.locationStatus == LocationStatus.locating;
    final download = controller.download;
    final backgroundDownload =
        controller.hasBackgroundDownload ? download : null;

    return Stack(
      children: [
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Row(
                children: [
                  const _BrandPill(),
                  const Spacer(),
                  _NetworkPill(online: controller.isOnline),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: topInset + 80,
          left: 14,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DownloadCta(
                enabled: !(download?.isActive ?? false),
                onTap: controller.startZoneSelection,
              ),
              if (backgroundDownload != null) ...[
                const SizedBox(height: 8),
                _BackgroundDownloadPill(
                  percent: backgroundDownload.percent,
                  onTap: controller.openDownloadSheet,
                ),
              ],
            ],
          ),
        ),
        Positioned(
          top: topInset + 80,
          right: 14,
          child: Column(
            children: [
              _CircleButton(
                icon: controller.hasPosition
                    ? Icons.my_location_rounded
                    : Icons.location_searching_rounded,
                highlighted: controller.hasPosition,
                loading: locating,
                tooltip: controller.hasPosition
                    ? 'Recentrer sur ma position'
                    : 'Me localiser',
                onTap: () {
                  if (controller.hasPosition) {
                    controller.recenterOnUser();
                  } else {
                    controller.locate();
                  }
                },
              ),
              const SizedBox(height: 8),
              _ZoomControls(
                onZoomIn: () => controller.zoomBy(1),
                onZoomOut: () => controller.zoomBy(-1),
              ),
            ],
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 30,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: const PositionCard(),
            ),
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 5,
          child: Center(child: _AttributionChip()),
        ),
      ],
    );
  }

  Widget _buildSelection(BuildContext context, AppController controller) {
    final topInset = MediaQuery.paddingOf(context).top;
    final size = widget.mapSize;
    final rect = _selectionRectFor(size);
    final bounds = controller.selectionBounds;
    final previewZoom = TileMath.recommendedMaxZoom(controller.currentZoom);
    final previewTiles = bounds == null
        ? 0
        : TileMath.countTiles(
            bounds,
            minZoom: TileMath.recommendedMinZoom(previewZoom),
            maxZoom: previewZoom,
          );

    return Stack(
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _ZoneSelectionPainter(rect: rect),
            ),
          ),
        ),
        Positioned(
          top: topInset + 12,
          left: 14,
          right: 14,
          child: Row(
            children: [
              _CircleButton(
                icon: Icons.close_rounded,
                size: 46,
                tooltip: 'Annuler la sélection',
                onTap: controller.cancelZoneSelection,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: BoxDecoration(
                    color: AppColors.cream.withValues(alpha: 0.96),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: AppColors.line.withValues(alpha: 0.9),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.ink.withValues(alpha: 0.12),
                        blurRadius: 16,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.pan_tool_alt_outlined,
                        size: 17,
                        color: AppColors.pine,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Déplacez et zoomez la carte pour cadrer la zone.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: AppColors.ink,
                            height: 1.25,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: rect.left,
          top: math.max(rect.top - 38, topInset + 68),
          width: rect.width,
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.orange,
                borderRadius: BorderRadius.circular(999),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.ink.withValues(alpha: 0.22),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Text(
                bounds == null
                    ? 'ZONE À TÉLÉCHARGER'
                    : '${formatExtent(bounds)}  ·  ${TileMath.formatCount(previewTiles)} tuiles',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontFamily: 'Barlow',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.3,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 28,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
                decoration: BoxDecoration(
                  color: AppColors.cream,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: AppColors.line.withValues(alpha: 0.9),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.ink.withValues(alpha: 0.14),
                      blurRadius: 26,
                      spreadRadius: -4,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.orangeSoft,
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(
                            Icons.crop_free_rounded,
                            color: AppColors.orange,
                            size: 21,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Zone sélectionnée',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontSize: 16.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                bounds == null
                                    ? 'Calcul de la zone…'
                                    : '${formatExtent(bounds)} · ${TileMath.zoomLabel(previewZoom)}',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: controller.cancelZoneSelection,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            child: const Text('Annuler'),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: FilledButton.icon(
                            onPressed: bounds == null
                                ? null
                                : controller.chooseSelectedZone,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(0, 48),
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                            ),
                            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                            label: const Text('Choisir cette zone'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: Text(
                        'Vous réglerez le niveau de détail juste après.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 5,
          child: Center(child: _AttributionChip()),
        ),
      ],
    );
  }
}

class _BrandPill extends StatelessWidget {
  const _BrandPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 7, 14, 7),
      decoration: BoxDecoration(
        color: AppColors.cream.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.85)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: const BrandLockup(markSize: 32, fontSize: 20),
    );
  }
}

class _NetworkPill extends StatelessWidget {
  const _NetworkPill({required this.online});

  final bool online;

  @override
  Widget build(BuildContext context) {
    final background = online
        ? AppColors.cream.withValues(alpha: 0.96)
        : AppColors.ink;
    final foreground = online ? AppColors.ink : AppColors.cream;
    final dot = online ? AppColors.green : AppColors.orange;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: online
              ? AppColors.line.withValues(alpha: 0.85)
              : AppColors.ink,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.10),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Text(
            online ? 'En ligne' : 'Hors ligne',
            style: TextStyle(
              fontFamily: 'Barlow',
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _DownloadCta extends StatelessWidget {
  const _DownloadCta({required this.enabled, required this.onTap});

  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: enabled ? AppColors.orange : AppColors.cream,
        borderRadius: BorderRadius.circular(18),
        border: enabled
            ? null
            : Border.all(color: AppColors.line.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: (enabled ? AppColors.orange : AppColors.ink)
                .withValues(alpha: enabled ? 0.30 : 0.10),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  enabled ? Icons.download_rounded : Icons.hourglass_top_rounded,
                  size: 19,
                  color: enabled ? Colors.white : AppColors.muted,
                ),
                const SizedBox(width: 7),
                Text(
                  enabled ? 'Télécharger la zone' : 'Téléchargement en cours',
                  style: TextStyle(
                    fontFamily: 'Barlow',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: enabled ? Colors.white : AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BackgroundDownloadPill extends StatelessWidget {
  const _BackgroundDownloadPill({required this.percent, required this.onTap});

  final int percent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 17,
                  height: 17,
                  child: CircularProgressIndicator(
                    value: percent / 100,
                    strokeWidth: 2.4,
                    color: AppColors.orange,
                    backgroundColor: Colors.white.withValues(alpha: 0.2),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Téléchargement $percent %',
                  style: const TextStyle(
                    fontFamily: 'Barlow',
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.cream,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.keyboard_arrow_up_rounded,
                  size: 18,
                  color: AppColors.cream,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({
    required this.icon,
    required this.onTap,
    this.highlighted = false,
    this.loading = false,
    this.size = 48,
    this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final bool highlighted;
  final bool loading;
  final double size;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final background = highlighted ? AppColors.blue : AppColors.cream;
    final foreground = highlighted ? Colors.white : AppColors.ink;

    Widget button = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background,
        shape: BoxShape.circle,
        border: highlighted
            ? null
            : Border.all(color: AppColors.line.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: loading ? null : onTap,
          child: Center(
            child: loading
                ? SizedBox(
                    width: size * 0.42,
                    height: size * 0.42,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: foreground,
                    ),
                  )
                : Icon(icon, size: size * 0.46, color: foreground),
          ),
        ),
      ),
    );

    if (tooltip != null) {
      button = Tooltip(message: tooltip!, child: button);
    }
    return button;
  }
}

class _ZoomControls extends StatelessWidget {
  const _ZoomControls({required this.onZoomIn, required this.onZoomOut});

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.14),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _ZoomButton(icon: Icons.add_rounded, tooltip: 'Zoom avant', onTap: onZoomIn),
            Container(width: 24, height: 1, color: AppColors.line),
            _ZoomButton(
              icon: Icons.remove_rounded,
              tooltip: 'Zoom arrière',
              onTap: onZoomOut,
            ),
          ],
        ),
      ),
    );
  }
}

class _ZoomButton extends StatelessWidget {
  const _ZoomButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 46,
          height: 42,
          child: Icon(icon, size: 22, color: AppColors.ink),
        ),
      ),
    );
  }
}

class _AttributionChip extends StatelessWidget {
  const _AttributionChip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.cream.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Text(
        '© OpenStreetMap · OpenFreeMap',
        style: TextStyle(
          fontFamily: 'Barlow',
          fontSize: 9.8,
          fontWeight: FontWeight.w500,
          height: 1.2,
          color: AppColors.muted,
        ),
      ),
    );
  }
}

class _ZoneSelectionPainter extends CustomPainter {
  const _ZoneSelectionPainter({required this.rect});

  final Rect rect;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Path()..addRect(Offset.zero & size);
    final rounded = RRect.fromRectAndRadius(rect, const Radius.circular(18));
    final hole = Path()..addRRect(rounded);
    final mask = Path.combine(PathOperation.difference, full, hole);
    canvas.drawPath(
      mask,
      Paint()..color = AppColors.pineDark.withValues(alpha: 0.5),
    );

    canvas.drawRRect(
      rounded,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.cream.withValues(alpha: 0.92),
    );

    final bracketPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..color = AppColors.orange;

    const length = 22.0;
    const radius = 18.0;
    final left = rect.left;
    final right = rect.right;
    final top = rect.top;
    final bottom = rect.bottom;

    // Coins supérieurs.
    canvas.drawPath(
      Path()
        ..moveTo(left, top + radius + length)
        ..lineTo(left, top + radius)
        ..arcToPoint(Offset(left + radius, top), radius: const Radius.circular(radius))
        ..lineTo(left + radius + length, top),
      bracketPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(right, top + radius + length)
        ..lineTo(right, top + radius)
        ..arcToPoint(Offset(right - radius, top), radius: const Radius.circular(radius), clockwise: false)
        ..lineTo(right - radius - length, top),
      bracketPaint,
    );
    // Coins inférieurs.
    canvas.drawPath(
      Path()
        ..moveTo(left, bottom - radius - length)
        ..lineTo(left, bottom - radius)
        ..arcToPoint(Offset(left + radius, bottom), radius: const Radius.circular(radius), clockwise: false)
        ..lineTo(left + radius + length, bottom),
      bracketPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(right, bottom - radius - length)
        ..lineTo(right, bottom - radius)
        ..arcToPoint(Offset(right - radius, bottom), radius: const Radius.circular(radius))
        ..lineTo(right - radius - length, bottom),
      bracketPaint,
    );

    // Repère central discret.
    final crossPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = AppColors.cream.withValues(alpha: 0.85);
    final center = rect.center;
    canvas.drawLine(center.translate(-7, 0), center.translate(-2, 0), crossPaint);
    canvas.drawLine(center.translate(2, 0), center.translate(7, 0), crossPaint);
    canvas.drawLine(center.translate(0, -7), center.translate(0, -2), crossPaint);
    canvas.drawLine(center.translate(0, 2), center.translate(0, 7), crossPaint);
  }

  @override
  bool shouldRepaint(covariant _ZoneSelectionPainter oldDelegate) {
    return oldDelegate.rect != rect;
  }
}
