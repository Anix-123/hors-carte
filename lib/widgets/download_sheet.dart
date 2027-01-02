import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../app_config.dart';
import '../models/download_task.dart';
import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../utils/geo_utils.dart';
import '../utils/tile_math.dart';

/// Feuille de configuration puis de suivi du téléchargement d'une zone.
class DownloadSheet extends StatefulWidget {
  const DownloadSheet({super.key});

  @override
  State<DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends State<DownloadSheet> {
  late final TextEditingController _nameController;
  bool _nameInitialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_nameInitialized) return;
    _nameInitialized = true;
    _nameController = TextEditingController(
      text: AppScope.read(context).defaultZoneName(),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final task = controller.download;
    final maxHeight = MediaQuery.sizeOf(context).height * 0.88;

    final String title;
    final String subtitle;
    final IconData icon;
    final Color iconColor;
    final Color iconBackground;
    final Widget body;

    if (task == null) {
      title = 'Télécharger la zone';
      final extent = controller.selectionBounds;
      subtitle = extent == null
          ? 'Choisissez le niveau de détail.'
          : 'Niveau de détail · ${formatExtent(extent)}';
      icon = Icons.download_rounded;
      iconColor = AppColors.orange;
      iconBackground = AppColors.orangeSoft;
      body = _buildConfigure(context, controller);
    } else {
      switch (task.phase) {
        case DownloadPhase.preparing:
        case DownloadPhase.downloading:
        case DownloadPhase.paused:
          title = task.name;
          subtitle = 'Téléchargement hors ligne · ${task.percent} %';
          icon = Icons.cloud_download_rounded;
          iconColor = AppColors.blue;
          iconBackground = AppColors.blueSoft;
          body = _buildActive(context, controller, task);
        case DownloadPhase.success:
          title = 'Zone prête';
          subtitle = task.name;
          icon = Icons.check_rounded;
          iconColor = AppColors.green;
          iconBackground = AppColors.greenSoft;
          body = _buildSuccess(context, controller, task);
        case DownloadPhase.failed:
          title = 'Téléchargement interrompu';
          subtitle = task.name;
          icon = Icons.cloud_off_rounded;
          iconColor = AppColors.danger;
          iconBackground = AppColors.dangerSoft;
          body = _buildFailed(context, controller, task);
      }
    }

    final close = task == null || !task.isActive
        ? controller.dismissFinishedDownload
        : controller.closeSheet;

    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.cream,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.22),
              blurRadius: 34,
              spreadRadius: -4,
              offset: const Offset(0, -10),
            ),
          ],
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.line,
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: iconBackground,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icon, color: iconColor, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontSize: 25,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: close,
                      tooltip: 'Fermer',
                      style: IconButton.styleFrom(
                        backgroundColor: AppColors.sand,
                        foregroundColor: AppColors.ink,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                body,
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Configuration
  // ---------------------------------------------------------------------------

  Widget _buildConfigure(BuildContext context, AppController controller) {
    final tiles = controller.selectionTileCount;
    final bytes = controller.selectionEstimatedBytes;
    final withinLimits = controller.selectionWithinLimits;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (kIsWeb) ...[
          const _Notice(
            icon: Icons.public_rounded,
            background: AppColors.orangeSoft,
            foreground: AppColors.orangeDark,
            text:
                'Aperçu web : le téléchargement hors ligne s’effectue sur Android ou iOS.',
          ),
          const SizedBox(height: 10),
        ],
        if (!controller.isOnline) ...[
          const _Notice(
            icon: Icons.wifi_off_rounded,
            background: AppColors.orangeSoft,
            foreground: AppColors.orangeDark,
            text:
                'Vous êtes hors ligne. Connectez-vous pour télécharger cette zone.',
          ),
          const SizedBox(height: 10),
        ],
        Text(
          'NOM DE LA ZONE',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: AppColors.ink,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 7),
        TextField(
          controller: _nameController,
          maxLength: 28,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) {
            if (controller.canStartDownload) {
              controller.startDownload(_nameController.text);
            }
          },
          style: const TextStyle(
            fontFamily: 'Barlow',
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: AppColors.ink,
          ),
          decoration: const InputDecoration(
            hintText: 'Ex. Centre-ville',
            counterText: '',
            prefixIcon: Icon(
              Icons.edit_location_alt_outlined,
              size: 19,
              color: AppColors.muted,
            ),
            prefixIconConstraints: BoxConstraints(minWidth: 42, minHeight: 42),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              'NIVEAU DE DÉTAIL',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.ink,
                letterSpacing: 1.2,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.mint,
                borderRadius: BorderRadius.circular(99),
              ),
              child: Text(
                '${TileMath.zoomLabel(controller.downloadMaxZoom)} · zoom ${controller.downloadMaxZoom}',
                style: const TextStyle(
                  fontFamily: 'Barlow',
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.pine,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Slider(
          value: controller.downloadMaxZoom.toDouble(),
          min: AppConfig.minDownloadZoom.toDouble(),
          max: AppConfig.maxDownloadZoom.toDouble(),
          divisions: AppConfig.maxDownloadZoom - AppConfig.minDownloadZoom,
          label: 'Zoom ${controller.downloadMaxZoom}',
          onChanged: (value) => controller.setDownloadMaxZoom(value.round()),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            children: [
              const Icon(Icons.layers_outlined, size: 14, color: AppColors.muted),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  'Zooms ${controller.downloadMinZoom} à ${controller.downloadMaxZoom} inclus · ${TileMath.zoomLabel(controller.downloadMaxZoom)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 12,
                    color: AppColors.muted,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _StatBox(
                label: 'TUILES',
                value: TileMath.formatCount(tiles),
                hint: 'max. ${TileMath.formatCount(TileMath.maxTilesPerDownload)}',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatBox(
                label: 'TAILLE ESTIMÉE',
                value: TileMath.formatBytes(bytes),
                hint: 'max. 50 Mo',
                warning: !withinLimits,
              ),
            ),
          ],
        ),
        if (!withinLimits) ...[
          const SizedBox(height: 10),
          const _Notice(
            icon: Icons.warning_amber_rounded,
            background: AppColors.dangerSoft,
            foreground: AppColors.danger,
            text:
                'Zone trop grande : réduisez le niveau de détail ou cadrez une zone plus petite.',
          ),
        ],
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.lock_outline_rounded, size: 15, color: AppColors.muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Tuiles OpenFreeMap : rues, noms et icônes inclus, enregistrés sur l’appareil.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: kIsWeb
              ? FilledButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.phone_iphone_rounded, size: 18),
                  label: const Text('Disponible sur Android et iOS'),
                )
              : FilledButton.icon(
                  onPressed: controller.canStartDownload
                      ? () => controller.startDownload(_nameController.text)
                      : null,
                  icon: Icon(
                    controller.isOnline
                        ? Icons.download_rounded
                        : Icons.wifi_off_rounded,
                    size: 19,
                  ),
                  label: Text(
                    !controller.isOnline
                        ? 'Connexion requise'
                        : 'Télécharger · ${TileMath.formatCount(tiles)} tuiles',
                  ),
                ),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: controller.dismissFinishedDownload,
            child: const Text('Annuler'),
          ),
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Téléchargement en cours / pause
  // ---------------------------------------------------------------------------

  Widget _buildActive(
    BuildContext context,
    AppController controller,
    DownloadTask task,
  ) {
    final paused = task.phase == DownloadPhase.paused;
    final preparing = task.phase == DownloadPhase.preparing;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '${task.percent} %',
              style: const TextStyle(
                fontFamily: 'BarlowCondensed',
                fontWeight: FontWeight.w700,
                fontSize: 52,
                height: 0.9,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    paused
                        ? 'Téléchargement en pause'
                        : preparing
                            ? 'Préparation des tuiles…'
                            : 'Enregistrement sur l’appareil',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    task.progressDetail,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: preparing && task.requiredResources == 0
                ? null
                : task.progress.clamp(0.0, 1.0),
            minHeight: 10,
            backgroundColor: AppColors.sand,
            color: paused ? AppColors.moss : AppColors.orange,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatBox(
                label: 'DÉTAIL',
                value: 'z${task.minZoom}–${task.maxZoom}',
                hint: TileMath.zoomLabel(task.maxZoom),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatBox(
                label: 'TAILLE',
                value: task.bytesLabel,
                hint: 'téléchargée jusqu’ici',
              ),
            ),
          ],
        ),
        if (paused) ...[
          const SizedBox(height: 12),
          const _Notice(
            icon: Icons.pause_circle_outline_rounded,
            background: AppColors.orangeSoft,
            foreground: AppColors.orangeDark,
            text:
                'Téléchargement en pause. Reprenez-le quand vous voulez, même après avoir fermé cette feuille.',
          ),
        ],
        const SizedBox(height: 16),
        if (paused)
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: controller.resumeDownload,
              icon: const Icon(Icons.play_arrow_rounded, size: 21),
              label: const Text('Reprendre'),
            ),
          )
        else
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: preparing ? null : controller.pauseDownload,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.pine,
                disabledBackgroundColor: AppColors.line,
              ),
              icon: const Icon(Icons.pause_rounded, size: 20),
              label: Text(preparing ? 'Préparation…' : 'Mettre en pause'),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: controller.closeSheet,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                label: const Text('Arrière-plan'),
              ),
            ),
            const SizedBox(width: 8),
            TextButton(
              onPressed: controller.cancelDownload,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.danger,
              ),
              child: const Text('Annuler'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline_rounded, size: 15, color: AppColors.muted),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Vous pouvez continuer à utiliser la carte. Le téléchargement se poursuit tant que l’application reste ouverte.',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Succès
  // ---------------------------------------------------------------------------

  Widget _buildSuccess(
    BuildContext context,
    AppController controller,
    DownloadTask task,
  ) {
    final storedBytes =
        task.bytes > 0 ? task.bytes : TileMath.estimateBytes(task.plannedTiles);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 68,
          height: 68,
          decoration: const BoxDecoration(
            color: AppColors.greenSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 36,
            color: AppColors.green,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Votre carte est prête',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 25),
        ),
        const SizedBox(height: 6),
        Text(
          '« ${task.name} » est enregistrée sur cet appareil. Elle reste disponible sans aucune connexion.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            fontSize: 13.5,
            color: AppColors.inkSoft,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _StatBox(
                label: 'TAILLE',
                value: TileMath.formatBytes(storedBytes),
                hint: 'sur l’appareil',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatBox(
                label: 'DÉTAIL',
                value: 'z${task.minZoom}–${task.maxZoom}',
                hint: TileMath.zoomLabel(task.maxZoom),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: () {
              controller.dismissFinishedDownload();
              controller.setTab(1);
            },
            icon: const Icon(Icons.layers_rounded, size: 19),
            label: const Text('Voir mes zones'),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: controller.dismissFinishedDownload,
            child: const Text('Rester sur la carte'),
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.airplanemode_active_rounded, size: 14, color: AppColors.muted),
            const SizedBox(width: 6),
            Text(
              'Testez dès maintenant en mode avion.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12),
            ),
          ],
        ),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Échec
  // ---------------------------------------------------------------------------

  Widget _buildFailed(
    BuildContext context,
    AppController controller,
    DownloadTask task,
  ) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 64,
          height: 64,
          decoration: const BoxDecoration(
            color: AppColors.dangerSoft,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.cloud_off_rounded,
            size: 32,
            color: AppColors.danger,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          task.errorMessage ?? 'Le téléchargement a échoué.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'La zone n’a pas été enregistrée. Vérifiez votre connexion puis réessayez.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            fontSize: 12.5,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: controller.retryDownload,
            icon: const Icon(Icons.refresh_rounded, size: 19),
            label: const Text('Réessayer'),
          ),
        ),
        const SizedBox(height: 4),
        Center(
          child: TextButton(
            onPressed: controller.dismissFinishedDownload,
            child: const Text('Fermer'),
          ),
        ),
      ],
    );
  }
}

class _StatBox extends StatelessWidget {
  const _StatBox({
    required this.label,
    required this.value,
    required this.hint,
    this.warning = false,
  });

  final String label;
  final String value;
  final String hint;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: warning ? AppColors.dangerSoft : AppColors.paper,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: warning
              ? AppColors.danger.withValues(alpha: 0.25)
              : AppColors.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontSize: 10.5,
              letterSpacing: 1.1,
              color: warning ? AppColors.danger : AppColors.muted,
            ),
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: monoStyle.copyWith(
                fontSize: 19,
                height: 1.1,
                color: warning ? AppColors.danger : AppColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            hint,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontSize: 11,
              height: 1.2,
              color: warning ? AppColors.danger : AppColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.background,
    required this.foreground,
    required this.text,
  });

  final IconData icon;
  final Color background;
  final Color foreground;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: foreground),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: 'Barlow',
                fontSize: 12.5,
                height: 1.35,
                fontWeight: FontWeight.w500,
                color: foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
