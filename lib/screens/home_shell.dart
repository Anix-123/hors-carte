import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import '../state/app_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/download_sheet.dart';
import 'map_screen.dart';
import 'zones_screen.dart';

/// Coque de l'application : carte, zones, navigation et feuille de téléchargement.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  StreamSubscription<String>? _messageSub;
  AppController? _listeningTo;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final controller = AppScope.read(context);
    if (identical(controller, _listeningTo)) return;
    _messageSub?.cancel();
    _listeningTo = controller;
    _messageSub = controller.messages.listen(_showMessage);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  @override
  void dispose() {
    _messageSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final sheetOpen = controller.sheetOpen;

    return Scaffold(
      backgroundColor: AppColors.paper,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: IndexedStack(
              index: controller.tab,
              children: const [MapScreen(), ZonesScreen()],
            ),
          ),
          if (sheetOpen)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: controller.closeSheet,
                child: ColoredBox(
                  color: AppColors.pineDark.withValues(alpha: 0.44),
                ),
              ),
            ),
          if (sheetOpen)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 280),
                curve: Curves.easeOutCubic,
                builder: (context, value, child) {
                  return Transform.translate(
                    offset: Offset(0, 30 * (1 - value)),
                    child: Opacity(opacity: value, child: child),
                  );
                },
                child: const DownloadSheet(),
              ),
            ),
        ],
      ),
      bottomNavigationBar: _BottomNav(
        tab: controller.tab,
        zoneCount: controller.zones.length,
        downloadPercent: controller.hasBackgroundDownload
            ? controller.download?.percent
            : null,
        onTap: controller.setTab,
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({
    required this.tab,
    required this.zoneCount,
    required this.downloadPercent,
    required this.onTap,
  });

  final int tab;
  final int zoneCount;
  final int? downloadPercent;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.cream,
        border: Border(
          top: BorderSide(color: AppColors.line.withValues(alpha: 0.85)),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withValues(alpha: 0.06),
            blurRadius: 18,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, 9, 14, 9 + bottomPadding),
        child: SizedBox(
          height: 50,
          child: Row(
            children: [
              Expanded(
                child: _NavItem(
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore_rounded,
                  label: 'Carte',
                  active: tab == 0,
                  badge: downloadPercent,
                  badgeSuffix: '%',
                  onTap: () => onTap(0),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _NavItem(
                  icon: Icons.download_for_offline_outlined,
                  activeIcon: Icons.download_for_offline_rounded,
                  label: 'Mes zones',
                  active: tab == 1,
                  badge: zoneCount > 0 ? zoneCount : null,
                  onTap: () => onTap(1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
    this.badge,
    this.badgeSuffix = '',
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;
  final int? badge;
  final String badgeSuffix;

  @override
  Widget build(BuildContext context) {
    final foreground = active ? AppColors.cream : AppColors.muted;
    return Material(
      color: active ? AppColors.pine : Colors.transparent,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(active ? activeIcon : icon, size: 21, color: foreground),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Barlow',
                  fontSize: 14.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: foreground,
                ),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 7),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.orange,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$badge$badgeSuffix',
                  style: const TextStyle(
                    fontFamily: 'Barlow',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
