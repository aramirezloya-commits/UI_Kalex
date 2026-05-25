import 'package:flutter/material.dart';

import 'package:kalex_ruta/routes/app_routes.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static const Color _primaryColor = Color(0xFF6663E9);
  static const Color _inkColor = Color(0xFF171A2B);
  static const Color _mutedColor = Color(0xFF626A7F);

  void _openLogin(BuildContext context) {
    Navigator.of(context).pushReplacementNamed(AppRoutes.accesoOperativo);
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final isWide = size.width >= 820;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned(
              top: -120,
              right: -100,
              child: _AccentCircle(size: 320, opacity: 0.08),
            ),
            const Positioned(
              bottom: -130,
              left: -100,
              child: _AccentCircle(size: 280, opacity: 0.06),
            ),
            Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: isWide ? 64 : 26,
                  vertical: isWide ? 48 : 32,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1120),
                  child: isWide
                      ? Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 6,
                              child: _HeroContent(
                                isWide: isWide,
                                onEnter: () => _openLogin(context),
                              ),
                            ),
                            const SizedBox(width: 56),
                            const Expanded(
                              flex: 5,
                              child: _LogisticsIllustration(),
                            ),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            _HeroContent(
                              isWide: isWide,
                              onEnter: () => _openLogin(context),
                            ),
                            const SizedBox(height: 38),
                            const _LogisticsIllustration(),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroContent extends StatelessWidget {
  const _HeroContent({
    required this.isWide,
    required this.onEnter,
  });

  final bool isWide;
  final VoidCallback onEnter;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment:
          isWide ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/kalex_logo.png',
          width: isWide ? 156 : 132,
          fit: BoxFit.contain,
        ),
        const SizedBox(height: 34),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: WelcomeScreen._primaryColor.withOpacity(0.08),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: WelcomeScreen._primaryColor.withOpacity(0.12),
            ),
          ),
          child: Text(
            'Operacion de rutas inteligente',
            style: textTheme.labelLarge?.copyWith(
              color: WelcomeScreen._primaryColor,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Gestiona tus rutas con Kalex Ruta',
          textAlign: isWide ? TextAlign.left : TextAlign.center,
          style: textTheme.displaySmall?.copyWith(
            color: WelcomeScreen._inkColor,
            fontWeight: FontWeight.w900,
            height: 1.05,
          ),
        ),
        const SizedBox(height: 18),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Text(
            'Organiza recorridos, ventas y operaciones de campo desde una experiencia clara, rapida y lista para equipos en movimiento.',
            textAlign: isWide ? TextAlign.left : TextAlign.center,
            style: textTheme.titleMedium?.copyWith(
              color: WelcomeScreen._mutedColor,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(height: 30),
        Align(
          alignment: isWide ? Alignment.centerLeft : Alignment.center,
          child: SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: onEnter,
              icon: const Icon(Icons.arrow_forward_rounded, size: 20),
              label: const Text('Entrar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: WelcomeScreen._primaryColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 24),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _LogisticsIllustration extends StatelessWidget {
  const _LogisticsIllustration();

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1.08,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                color: const Color(0xFFF7F8FF),
                border: Border.all(
                  color: WelcomeScreen._primaryColor.withOpacity(0.08),
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: CustomPaint(
              painter: _IllustrationRoutePainter(),
            ),
          ),
          const Positioned(
            top: 34,
            left: 30,
            child: _InfoCard(
              icon: Icons.route_rounded,
              title: '12 rutas',
              subtitle: 'Planificadas',
            ),
          ),
          const Positioned(
            right: 28,
            top: 82,
            child: _PinMarker(icon: Icons.storefront_rounded),
          ),
          const Positioned(
            left: 54,
            bottom: 72,
            child: _PinMarker(icon: Icons.inventory_2_rounded),
          ),
          Positioned(
            right: 38,
            bottom: 34,
            child: _InfoCard(
              icon: Icons.schedule_rounded,
              title: 'Entrega',
              subtitle: 'En tiempo',
              compact: true,
              color: const Color(0xFF1EB980),
            ),
          ),
          const Positioned(
            child: _TruckBadge(),
          ),
        ],
      ),
    );
  }
}

class _IllustrationRoutePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final routePaint = Paint()
      ..color = WelcomeScreen._primaryColor.withOpacity(0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final routeHighlight = Paint()
      ..color = WelcomeScreen._primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;

    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.72)
      ..cubicTo(
        size.width * 0.30,
        size.height * 0.18,
        size.width * 0.56,
        size.height * 0.82,
        size.width * 0.82,
        size.height * 0.26,
      );

    canvas.drawPath(path, routePaint);
    final metric = path.computeMetrics().first;
    canvas.drawPath(metric.extractPath(0, metric.length * 0.72), routeHighlight);

    final dotPaint = Paint()..color = Colors.white;
    final ringPaint = Paint()
      ..color = WelcomeScreen._primaryColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;

    for (final value in [0.0, 0.46, 1.0]) {
      final tangent = metric.getTangentForOffset(metric.length * value);
      if (tangent == null) continue;
      canvas.drawCircle(tangent.position, 12, dotPaint);
      canvas.drawCircle(tangent.position, 12, ringPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _TruckBadge extends StatelessWidget {
  const _TruckBadge();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 118,
      height: 118,
      decoration: BoxDecoration(
        color: WelcomeScreen._primaryColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: WelcomeScreen._primaryColor.withOpacity(0.28),
            blurRadius: 36,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: const Icon(
        Icons.local_shipping_rounded,
        color: Colors.white,
        size: 56,
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.compact = false,
    this.color = WelcomeScreen._primaryColor,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool compact;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: compact ? 128 : 150,
      padding: EdgeInsets.all(compact ? 14 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF293056).withOpacity(0.10),
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WelcomeScreen._inkColor,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: WelcomeScreen._mutedColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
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

class _PinMarker extends StatelessWidget {
  const _PinMarker({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: WelcomeScreen._primaryColor.withOpacity(0.16),
            blurRadius: 22,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Icon(
        icon,
        color: WelcomeScreen._primaryColor,
        size: 26,
      ),
    );
  }
}

class _AccentCircle extends StatelessWidget {
  const _AccentCircle({
    required this.size,
    required this.opacity,
  });

  final double size;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: WelcomeScreen._primaryColor.withOpacity(opacity),
      ),
    );
  }
}
