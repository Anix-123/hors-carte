import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'screens/home_shell.dart';
import 'state/app_controller.dart';
import 'state/app_scope.dart';
import 'theme/app_theme.dart';
import 'widgets/brand_mark.dart';

class HorsCarteApp extends StatefulWidget {
  const HorsCarteApp({super.key});

  @override
  State<HorsCarteApp> createState() => _HorsCarteAppState();
}

class _HorsCarteAppState extends State<HorsCarteApp> {
  late final AppController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AppController();
    unawaited(_controller.init());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: _controller,
      child: MaterialApp(
        title: 'Hors-Carte',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const _ShowcaseGate(),
      ),
    );
  }
}

/// Sur mobile, l'application occupe tout l'écran.
/// Sur le Web large, elle est présentée dans un cadre de téléphone.
class _ShowcaseGate extends StatelessWidget {
  const _ShowcaseGate();

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) return const HomeShell();
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 980 || constraints.maxHeight < 620) {
          return const HomeShell();
        }
        return const _DesktopShowcase();
      },
    );
  }
}

class _DesktopShowcase extends StatelessWidget {
  const _DesktopShowcase();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pineDark,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final phoneHeight = math.min(constraints.maxHeight - 44, 872.0);
          final phoneWidth = 414.0;
          final innerHeight = phoneHeight - 18;
          final compact = constraints.maxHeight < 760;

          return Stack(
            children: [
              const Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF0B211C),
                        Color(0xFF163F35),
                        Color(0xFF1C4A3E),
                      ],
                    ),
                  ),
                ),
              ),
              const Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(painter: _ContourBackdropPainter()),
                ),
              ),
              Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 44, vertical: 22),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: constraints.maxWidth > 1180 ? 500 : 430,
                        child: SingleChildScrollView(
                          child: _ShowcaseCopy(compact: compact),
                        ),
                      ),
                      SizedBox(width: compact ? 44 : 72),
                      _PhoneFrame(
                        width: phoneWidth,
                        height: phoneHeight,
                        innerHeight: innerHeight,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ShowcaseCopy extends StatelessWidget {
  const _ShowcaseCopy({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const BrandLockup(
          onDark: true,
          markSize: 42,
          fontSize: 27,
          showTagline: true,
        ),
        SizedBox(height: compact ? 28 : 44),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.orange.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.orange.withValues(alpha: 0.42),
            ),
          ),
          child: const Text(
            'CARTE HORS LIGNE  ·  GPS HAUTE PRÉCISION',
            style: TextStyle(
              fontFamily: 'Barlow',
              fontWeight: FontWeight.w600,
              fontSize: 11.5,
              letterSpacing: 1.4,
              color: Color(0xFFFFB796),
            ),
          ),
        ),
        SizedBox(height: compact ? 18 : 26),
        Text(
          'Votre carte,\nmême sans réseau.',
          style: TextStyle(
            fontFamily: 'BarlowCondensed',
            fontWeight: FontWeight.w700,
            fontSize: compact ? 58 : 78,
            height: 0.92,
            letterSpacing: -0.6,
            color: AppColors.cream,
          ),
        ),
        SizedBox(height: compact ? 18 : 24),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Text(
            'Cadrez une zone sur la carte, téléchargez-la depuis l’application mobile, puis retrouvez votre position exacte sur le terrain — sans aucune connexion.',
            style: TextStyle(
              fontFamily: 'Barlow',
              fontSize: compact ? 15.5 : 17.5,
              height: 1.45,
              color: AppColors.mint.withValues(alpha: 0.86),
            ),
          ),
        ),
        SizedBox(height: compact ? 22 : 34),
        const _FeatureRow(
          number: '01',
          title: 'Cadrez la zone',
          detail: 'Déplacez la carte et choisissez le niveau de détail.',
        ),
        const _FeatureRow(
          number: '02',
          title: 'Téléchargez la carte',
          detail: 'Rues, noms et icônes sont enregistrés sur l’appareil.',
        ),
        const _FeatureRow(
          number: '03',
          title: 'Localisez-vous',
          detail: 'Coordonnées, précision, altitude et cap en direct.',
          last: true,
        ),
        SizedBox(height: compact ? 22 : 34),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.phone_iphone_rounded,
                size: 17,
                color: Color(0xFFFFB796),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Aperçu web. Le téléchargement hors ligne s’active sur Android et iOS.',
                  style: TextStyle(
                    fontFamily: 'Barlow',
                    fontSize: 12.5,
                    height: 1.3,
                    color: AppColors.mint.withValues(alpha: 0.78),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Tuiles et style : OpenFreeMap · Données © OpenStreetMap',
          style: TextStyle(
            fontFamily: 'Barlow',
            fontSize: 11.5,
            letterSpacing: 0.2,
            color: AppColors.mint.withValues(alpha: 0.5),
          ),
        ),
      ],
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.number,
    required this.title,
    required this.detail,
    this.last = false,
  });

  final String number;
  final String title;
  final String detail;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: last ? 0 : 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.cream.withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.cream.withValues(alpha: 0.16)),
            ),
            child: Text(
              number,
              style: const TextStyle(
                fontFamily: 'DMMono',
                fontSize: 11.5,
                color: AppColors.cream,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontFamily: 'Barlow',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.cream,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  detail,
                  style: TextStyle(
                    fontFamily: 'Barlow',
                    fontSize: 13.5,
                    height: 1.35,
                    color: AppColors.mint.withValues(alpha: 0.68),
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

class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({
    required this.width,
    required this.height,
    required this.innerHeight,
  });

  final double width;
  final double height;
  final double innerHeight;

  @override
  Widget build(BuildContext context) {
    final innerWidth = width - 18;
    return Container(
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: const Color(0xFF091B17),
        borderRadius: BorderRadius.circular(52),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 64,
            spreadRadius: -4,
            offset: const Offset(0, 30),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(43),
        child: SizedBox(
          width: innerWidth,
          height: innerHeight,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(
              size: Size(innerWidth, innerHeight),
              padding: EdgeInsets.zero,
              viewPadding: EdgeInsets.zero,
              viewInsets: EdgeInsets.zero,
            ),
            child: const HomeShell(),
          ),
        ),
      ),
    );
  }
}

class _ContourBackdropPainter extends CustomPainter {
  const _ContourBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..color = AppColors.mint.withValues(alpha: 0.075);

    for (var i = 0; i < 10; i++) {
      final baseY = size.height * 0.28 + i * 58.0;
      final path = Path();
      for (double x = -40; x <= size.width + 40; x += 20) {
        final y = baseY +
            math.sin(x / 145 + i * 0.7) * 34 +
            math.cos(x / 310 - i * 0.45) * 24;
        if (x == -40) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, linePaint);
    }

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.orange.withValues(alpha: 0.16),
          AppColors.orange.withValues(alpha: 0),
        ],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.18, size.height * 0.18),
          radius: size.width * 0.36,
        ),
      );
    canvas.drawCircle(
      Offset(size.width * 0.18, size.height * 0.18),
      size.width * 0.36,
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ContourBackdropPainter oldDelegate) => false;
}
