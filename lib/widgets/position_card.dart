import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../utils/geo_utils.dart';

/// Carte flottante en bas de la carte : position exacte ou invitation à se localiser.
class PositionCard extends StatelessWidget {
  const PositionCard({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final status = controller.locationStatus;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.cream,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.line.withValues(alpha: 0.9)),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.11),
            blurRadius: 26,
            spreadRadius: -4,
            offset: const Offset(0, 10),
          ),
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(18, 15, 18, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PositionHeader(status: status, accuracy: controller.position?.accuracy),
          const SizedBox(height: 10),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              transitionBuilder: (child, animation) => FadeTransition(
                opacity: animation,
                child: child,
              ),
              child: KeyedSubtree(
                key: ValueKey(status),
                child: _buildBody(context, controller, status),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppController controller,
    LocationStatus status,
  ) {
    switch (status) {
      case LocationStatus.tracking:
        return _TrackingBody(controller: controller);
      case LocationStatus.idle:
        return _PromptBody(
          icon: Icons.location_searching_rounded,
          iconColor: AppColors.orange,
          iconBackground: AppColors.orangeSoft,
          title: 'Localisez-vous',
          message:
              'Autorisez le GPS pour afficher votre position exacte sur la carte.',
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: controller.locate,
                icon: const Icon(Icons.my_location_rounded, size: 18),
                label: const Text('Me localiser'),
              ),
            ),
          ],
        );
      case LocationStatus.requesting:
      case LocationStatus.locating:
        return _PromptBody(
          icon: Icons.gps_fixed_rounded,
          iconColor: AppColors.blue,
          iconBackground: AppColors.blueSoft,
          title: 'Recherche de votre position…',
          message:
              'Le GPS peut prendre quelques secondes, surtout à l’intérieur.',
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: const LinearProgressIndicator(minHeight: 6),
            ),
            const SizedBox(height: 8),
            Text(
              'Autorisation et signal satellite en cours.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12),
            ),
          ],
        );
      case LocationStatus.denied:
        return _PromptBody(
          icon: Icons.location_off_outlined,
          iconColor: AppColors.orangeDark,
          iconBackground: AppColors.orangeSoft,
          title: 'Accès à la position refusé',
          message:
              'Autorisez la localisation pour voir votre position exacte sur la carte.',
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: controller.locate,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Réessayer'),
              ),
            ),
          ],
        );
      case LocationStatus.deniedForever:
        return _PromptBody(
          icon: Icons.lock_outline_rounded,
          iconColor: AppColors.orangeDark,
          iconBackground: AppColors.orangeSoft,
          title: 'Localisation bloquée',
          message:
              'Ouvrez les réglages de l’application pour autoriser l’accès à la position.',
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: controller.openLocationSettings,
                icon: const Icon(Icons.settings_rounded, size: 18),
                label: const Text('Ouvrir les réglages'),
              ),
            ),
          ],
        );
      case LocationStatus.serviceDisabled:
        return _PromptBody(
          icon: Icons.location_disabled_rounded,
          iconColor: AppColors.orangeDark,
          iconBackground: AppColors.orangeSoft,
          title: 'Localisation désactivée',
          message:
              'Activez le service de localisation de l’appareil, puis réessayez.',
          children: [
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: controller.openLocationSettings,
                    icon: const Icon(Icons.settings_rounded, size: 18),
                    label: const Text('Réglages'),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    onPressed: controller.locate,
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 52),
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                    ),
                    child: const Text('Réessayer'),
                  ),
                ),
              ],
            ),
          ],
        );
      case LocationStatus.error:
        return _PromptBody(
          icon: Icons.wrong_location_outlined,
          iconColor: AppColors.orangeDark,
          iconBackground: AppColors.orangeSoft,
          title: 'Position introuvable',
          message:
              controller.locationError ??
              'Le GPS n’a pas fourni de position. Placez-vous à l’extérieur puis réessayez.',
          children: [
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: controller.locate,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Réessayer'),
              ),
            ),
          ],
        );
    }
  }
}

class _PositionHeader extends StatelessWidget {
  const _PositionHeader({required this.status, required this.accuracy});

  final LocationStatus status;
  final double? accuracy;

  @override
  Widget build(BuildContext context) {
    final locating = status == LocationStatus.requesting ||
        status == LocationStatus.locating;
    final tracking = status == LocationStatus.tracking;

    final Color dotColor;
    if (tracking) {
      dotColor = AppColors.blue;
    } else if (locating) {
      dotColor = AppColors.orange;
    } else {
      dotColor = AppColors.muted;
    }

    String chipLabel;
    Color chipBackground;
    Color chipForeground;
    if (tracking && accuracy != null) {
      final meters = accuracy!.round();
      final good = meters <= 50;
      chipLabel = '± $meters m';
      chipBackground = good ? AppColors.greenSoft : AppColors.orangeSoft;
      chipForeground = good ? AppColors.green : AppColors.orangeDark;
    } else if (locating) {
      chipLabel = 'RECHERCHE GPS';
      chipBackground = AppColors.orangeSoft;
      chipForeground = AppColors.orangeDark;
    } else {
      chipLabel = 'GPS INACTIF';
      chipBackground = AppColors.sand;
      chipForeground = AppColors.muted;
    }

    return Row(
      children: [
        if (locating)
          const SizedBox(
            width: 15,
            height: 15,
            child: CircularProgressIndicator(strokeWidth: 2.2),
          )
        else
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: dotColor.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
            ),
          ),
        const SizedBox(width: 8),
        Text(
          'MA POSITION',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.ink,
            fontWeight: FontWeight.w700,
            fontSize: 11.5,
            letterSpacing: 1.3,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: chipBackground,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            chipLabel,
            style: TextStyle(
              fontFamily: 'Barlow',
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: chipForeground,
            ),
          ),
        ),
      ],
    );
  }
}

class _TrackingBody extends StatelessWidget {
  const _TrackingBody({required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final position = controller.position!;
    final accuracy = position.accuracy.isFinite ? position.accuracy.round() : 0;
    final goodAccuracy = accuracy <= 50;

    final hasAltitude = position.altitude.isFinite && position.altitude > -1000;
    final altitudeLabel = hasAltitude ? '${position.altitude.round()} m' : '—';
    final speedKmh = position.speed.isFinite && position.speed > 0
        ? position.speed * 3.6
        : 0.0;
    final speedLabel = speedKmh > 0
        ? '${speedKmh.toStringAsFixed(speedKmh >= 10 ? 0 : 1).replaceAll('.', ',')} km/h'
        : '0 km/h';
    final hasHeading =
        position.heading.isFinite && position.heading >= 0 && position.heading <= 360;
    final headingLabel = hasHeading
        ? '${position.heading.round()}° ${cardinalFromHeading(position.heading)}'
        : '—';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatLatitude(position.latitude),
                    style: monoStyle.copyWith(
                      fontSize: 24,
                      height: 1.22,
                      letterSpacing: -0.9,
                    ),
                  ),
                  Text(
                    formatLongitude(position.longitude),
                    style: monoStyle.copyWith(
                      fontSize: 24,
                      height: 1.22,
                      letterSpacing: -0.9,
                    ),
                  ),
                  const SizedBox(height: 7),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      '${formatDms(position.latitude, latitude: true)}  ·  ${formatDms(position.longitude, latitude: false)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11.5,
                        color: AppColors.muted,
                        height: 1.3,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              width: 86,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
              decoration: BoxDecoration(
                color: goodAccuracy ? AppColors.greenSoft : AppColors.orangeSoft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.gps_fixed_rounded,
                    size: 17,
                    color: goodAccuracy ? AppColors.green : AppColors.orangeDark,
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '± $accuracy m',
                      style: monoStyle.copyWith(
                        fontSize: 14,
                        color: goodAccuracy ? AppColors.green : AppColors.orangeDark,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'précision',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10.5,
                      height: 1.1,
                      color: goodAccuracy ? AppColors.green : AppColors.orangeDark,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            _MetricChip(
              icon: Icons.terrain_rounded,
              label: 'Altitude',
              value: altitudeLabel,
            ),
            _MetricChip(
              icon: Icons.speed_rounded,
              label: 'Vitesse',
              value: speedLabel,
            ),
            _MetricChip(
              icon: Icons.explore_outlined,
              label: 'Cap',
              value: headingLabel,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _copyCoordinates(context, position.latitude, position.longitude),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: const Text('Copier'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                onPressed: controller.recenterOnUser,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 46),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                ),
                icon: const Icon(Icons.my_location_rounded, size: 17),
                label: const Text('Recentrer'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 9),
        Row(
          children: [
            const Icon(Icons.schedule_rounded, size: 13, color: AppColors.muted),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                'Mis à jour à ${_formatTime(position.timestamp)} · GPS haute précision',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11.5,
                  color: AppColors.muted,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Future<void> _copyCoordinates(
    BuildContext context,
    double latitude,
    double longitude,
  ) async {
    await Clipboard.setData(
      ClipboardData(text: formatPlainCoordinates(latitude, longitude)),
    );
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Coordonnées copiées.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final local = timestamp.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}:${two(local.second)}';
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.sand,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.muted),
          const SizedBox(width: 5),
          Text(
            '$label ',
            style: const TextStyle(
              fontFamily: 'Barlow',
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: AppColors.muted,
              height: 1.2,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontFamily: 'Barlow',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
              height: 1.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _PromptBody extends StatelessWidget {
  const _PromptBody({
    required this.icon,
    required this.iconColor,
    required this.iconBackground,
    required this.title,
    required this.message,
    required this.children,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBackground;
  final String title;
  final String message;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: iconBackground,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 13,
                      height: 1.35,
                      color: AppColors.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ...children,
      ],
    );
  }
}
