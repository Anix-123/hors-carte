import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../models/offline_zone.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../utils/tile_math.dart';
import '../widgets/brand_mark.dart';

/// Liste des zones enregistrées sur l'appareil et espace de stockage utilisé.
class ZonesScreen extends StatefulWidget {
  const ZonesScreen({super.key});

  @override
  State<ZonesScreen> createState() => _ZonesScreenState();
}

class _ZonesScreenState extends State<ZonesScreen> {
  int? _pendingDeleteId;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final zones = controller.zones;
    final activeDownload =
        controller.download?.isActive ?? false ? controller.download : null;

    return ColoredBox(
      color: AppColors.paper,
      child: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: controller.refreshZones,
          color: AppColors.orange,
          backgroundColor: AppColors.cream,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mes zones',
                          style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                            fontSize: 35,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'Vos cartes, prêtes même sans réseau.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 13.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  _HeaderRoundButton(
                    icon: Icons.refresh_rounded,
                    tooltip: 'Actualiser les zones',
                    loading: controller.zonesLoading,
                    onTap: controller.refreshZones,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _StorageCard(
                zoneCount: zones.length,
                totalBytes: controller.totalZoneBytes,
              ),
              if (activeDownload != null) ...[
                const SizedBox(height: 12),
                _ActiveDownloadBanner(
                  name: activeDownload.name,
                  percent: activeDownload.percent,
                  onTap: controller.openDownloadSheet,
                ),
              ],
              if (kIsWeb) ...[
                const SizedBox(height: 12),
                const _InfoCard(
                  icon: Icons.public_rounded,
                  iconBackground: AppColors.orangeSoft,
                  iconColor: AppColors.orangeDark,
                  title: 'Application mobile',
                  message:
                      'Le téléchargement hors ligne s’active sur Android et iOS.',
                ),
              ],
              if (zones.isNotEmpty) ...[
                const SizedBox(height: 12),
                const _InfoCard(
                  icon: Icons.airplanemode_active_rounded,
                  iconBackground: AppColors.mint,
                  iconColor: AppColors.pine,
                  title: 'Testez le hors-ligne',
                  message:
                      'Activez le mode avion, puis ouvrez une zone ci-dessous : la carte reste disponible.',
                ),
              ],
              const SizedBox(height: 18),
              Row(
                children: [
                  Text(
                    'Zones enregistrées',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (zones.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.sand,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${zones.length}',
                        style: const TextStyle(
                          fontFamily: 'DMMono',
                          fontSize: 11,
                          color: AppColors.inkSoft,
                        ),
                      ),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Limite : 3 000 tuiles et 50 Mo par zone',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (controller.zonesError != null)
                _ErrorCard(
                  message: controller.zonesError!,
                  onRetry: controller.refreshZones,
                )
              else if (controller.zonesLoading && zones.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 38),
                  child: Column(
                    children: [
                      SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(strokeWidth: 2.6),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Lecture des zones enregistrées…',
                        style: TextStyle(
                          fontFamily: 'Barlow',
                          fontSize: 13,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                )
              else if (zones.isEmpty)
                _EmptyZones(onChooseZone: controller.startZoneSelection)
              else
                ...zones.map(
                  (zone) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ZoneCard(
                      zone: zone,
                      pendingDelete: _pendingDeleteId == zone.id,
                      onShow: () => controller.showZoneOnMap(zone),
                      onAskDelete: () => setState(() => _pendingDeleteId = zone.id),
                      onCancelDelete: () => setState(() => _pendingDeleteId = null),
                      onConfirmDelete: () {
                        setState(() => _pendingDeleteId = null);
                        controller.deleteZone(zone);
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HeaderRoundButton extends StatelessWidget {
  const _HeaderRoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.loading = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: AppColors.cream,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.line),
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
                  ? const SizedBox(
                      width: 17,
                      height: 17,
                      child: CircularProgressIndicator(strokeWidth: 2.2),
                    )
                  : Icon(icon, size: 21, color: AppColors.ink),
            ),
          ),
        ),
      ),
    );
  }
}

class _StorageCard extends StatelessWidget {
  const _StorageCard({required this.zoneCount, required this.totalBytes});

  final int zoneCount;
  final int totalBytes;

  @override
  Widget build(BuildContext context) {
    final hasZones = zoneCount > 0;
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.pine, Color(0xFF215548)],
          ),
        ),
        child: Stack(
          children: [
            Positioned(
              right: -34,
              top: -48,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.cream.withValues(alpha: 0.07),
                    width: 18,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 30,
              bottom: -64,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.cream.withValues(alpha: 0.05),
                    width: 14,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'STOCKAGE HORS LIGNE',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontSize: 10.5,
                            letterSpacing: 1.3,
                            color: AppColors.mint.withValues(alpha: 0.78),
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          hasZones
                              ? '$zoneCount ${zoneCount > 1 ? 'zones prêtes' : 'zone prête'}'
                              : 'Aucune zone',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontSize: 27,
                            color: AppColors.cream,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          hasZones
                              ? '${TileMath.formatBytes(totalBytes)} enregistrés sur cet appareil'
                              : 'Téléchargez votre première carte.',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontSize: 12.5,
                            color: AppColors.mint.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.cream.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.cream.withValues(alpha: 0.18),
                      ),
                    ),
                    child: const Icon(
                      Icons.offline_pin_rounded,
                      color: AppColors.cream,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActiveDownloadBanner extends StatelessWidget {
  const _ActiveDownloadBanner({
    required this.name,
    required this.percent,
    required this.onTap,
  });

  final String name;
  final int percent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.ink,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    value: percent / 100,
                    strokeWidth: 2.6,
                    color: AppColors.orange,
                    backgroundColor: Colors.white.withValues(alpha: 0.18),
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    'Téléchargement de « $name » · $percent %',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Barlow',
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.cream,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.keyboard_arrow_up_rounded,
                  color: AppColors.cream,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.iconBackground,
    required this.iconColor,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final Color iconBackground;
  final Color iconColor;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.9)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontSize: 13.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12.5,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: AppColors.danger, size: 20),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontFamily: 'Barlow',
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.danger,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

class _EmptyZones extends StatelessWidget {
  const _EmptyZones({required this.onChooseZone});

  final VoidCallback onChooseZone;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.9)),
      ),
      child: Column(
        children: [
          SizedBox(
            width: 84,
            height: 84,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 84,
                  height: 84,
                  decoration: const BoxDecoration(
                    color: AppColors.mint,
                    shape: BoxShape.circle,
                  ),
                ),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.pine.withValues(alpha: 0.14),
                    ),
                  ),
                ),
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.pine.withValues(alpha: 0.18),
                    ),
                  ),
                ),
                const BrandMark(size: 38),
                Positioned(
                  right: 10,
                  top: 18,
                  child: Container(
                    width: 11,
                    height: 11,
                    decoration: BoxDecoration(
                      color: AppColors.orange,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.cream, width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'La carte vous attend',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 24),
          ),
          const SizedBox(height: 5),
          Text(
            'Aucune zone n’est encore téléchargée. Choisissez une zone sur la carte pour l’emporter partout.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              fontSize: 13,
              height: 1.38,
              color: AppColors.inkSoft,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: onChooseZone,
              icon: const Icon(Icons.add_location_alt_outlined, size: 19),
              label: const Text('Choisir une zone sur la carte'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ZoneCard extends StatelessWidget {
  const _ZoneCard({
    required this.zone,
    required this.pendingDelete,
    required this.onShow,
    required this.onAskDelete,
    required this.onCancelDelete,
    required this.onConfirmDelete,
  });

  final OfflineZone zone;
  final bool pendingDelete;
  final VoidCallback onShow;
  final VoidCallback onAskDelete;
  final VoidCallback onCancelDelete;
  final VoidCallback onConfirmDelete;

  @override
  Widget build(BuildContext context) {
    final ready = zone.health == ZoneHealth.ready;
    final statusText = !zone.statusKnown
        ? 'À vérifier'
        : ready
            ? 'Prête'
            : 'Incomplète';
    final statusBackground = !zone.statusKnown
        ? AppColors.sand
        : ready
            ? AppColors.greenSoft
            : AppColors.orangeSoft;
    final statusForeground = !zone.statusKnown
        ? AppColors.muted
        : ready
            ? AppColors.green
            : AppColors.orangeDark;

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 13, 13, 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: CustomPaint(
                    size: const Size(58, 58),
                    painter: _ZoneThumbPainter(),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              zone.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontSize: 16.5,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: statusBackground,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  ready
                                      ? Icons.check_circle_rounded
                                      : Icons.pending_outlined,
                                  size: 12,
                                  color: statusForeground,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  statusText,
                                  style: TextStyle(
                                    fontFamily: 'Barlow',
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                    color: statusForeground,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${zone.zoomRangeLabel}  ·  ${zone.sizeLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Créée le ${zone.dateLabel}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 6, 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    ready ? 'Disponible sans réseau' : zone.progressLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 11.5,
                      color: ready ? AppColors.muted : AppColors.orangeDark,
                    ),
                  ),
                ),
                TextButton.icon(
                  onPressed: onShow,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.map_outlined, size: 17),
                  label: const Text('Afficher'),
                ),
                IconButton(
                  onPressed: onAskDelete,
                  tooltip: 'Supprimer la zone',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          if (pendingDelete)
            Container(
              width: double.infinity,
              color: AppColors.dangerSoft,
              padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Supprimer « ${zone.name} » ?',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontFamily: 'Barlow',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.danger,
                        height: 1.25,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: onCancelDelete,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.ink,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    child: const Text('Annuler'),
                  ),
                  FilledButton(
                    onPressed: onConfirmDelete,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      minimumSize: const Size(0, 36),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      textStyle: const TextStyle(
                        fontFamily: 'Barlow',
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    child: const Text('Supprimer'),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ZoneThumbPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = const Color(0xFFE7E0D0);
    canvas.drawRect(Offset.zero & size, background);

    final park = Paint()..color = const Color(0xFFC6DEBF);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.06, size.height * 0.5, size.width * 0.34, size.height * 0.36),
        const Radius.circular(7),
      ),
      park,
    );

    final river = Paint()
      ..color = const Color(0xFFA9D2DD)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final riverPath = Path()
      ..moveTo(-4, size.height * 0.2)
      ..quadraticBezierTo(
        size.width * 0.42,
        size.height * 0.04,
        size.width * 0.56,
        size.height * 0.42,
      )
      ..quadraticBezierTo(
        size.width * 0.7,
        size.height * 0.8,
        size.width + 4,
        size.height * 0.7,
      );
    canvas.drawPath(riverPath, river);

    final street = Paint()
      ..color = Colors.white.withValues(alpha: 0.86)
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, size.height * 0.74),
      Offset(size.width, size.height * 0.42),
      street,
    );
    canvas.drawLine(
      Offset(size.width * 0.24, 0),
      Offset(size.width * 0.5, size.height),
      street,
    );
    canvas.drawLine(
      Offset(size.width * 0.74, 0),
      Offset(size.width * 0.86, size.height),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.68)
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );

    final marker = Offset(size.width * 0.64, size.height * 0.45);
    canvas.drawCircle(
      marker,
      12,
      Paint()..color = AppColors.orange.withValues(alpha: 0.2),
    );
    canvas.drawCircle(marker, 5.5, Paint()..color = AppColors.orange);
    canvas.drawCircle(
      marker,
      5.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppColors.cream,
    );
  }

  @override
  bool shouldRepaint(covariant _ZoneThumbPainter oldDelegate) => false;
}
