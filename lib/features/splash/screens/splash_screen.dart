import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'package:kalex_ruta/routes/app_routes.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  static const Color _primaryColor = Color(0xFF6663E9);

  late final AnimationController _introController;
  late final AnimationController _routeController;
  late final AnimationController _dotsController;
  late final Animation<double> _fadeAnimation;
  late final Animation<double> _scaleAnimation;
  Timer? _navigationTimer;

  @override
  void initState() {
    super.initState();

    _introController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );
    _routeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2100),
    )..repeat();
    _dotsController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();

    _fadeAnimation = CurvedAnimation(
      parent: _introController,
      curve: Curves.easeOut,
    );
    _scaleAnimation = Tween<double>(begin: 0.88, end: 1).animate(
      CurvedAnimation(
        parent: _introController,
        curve: Curves.easeOutBack,
      ),
    );

    _introController.forward();
    _navigationTimer = Timer(const Duration(seconds: 3), _goToWelcome);
  }

  void _goToWelcome() {
    if (!mounted) return;

    Navigator.of(context).pushReplacementNamed(AppRoutes.welcome);
  }

  @override
  void dispose() {
    _navigationTimer?.cancel();
    _introController.dispose();
    _routeController.dispose();
    _dotsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _primaryColor,
      body: SafeArea(
        child: Stack(
          children: [
            const Positioned(
              top: -88,
              right: -52,
              child: _GlowCircle(size: 230, opacity: 0.12),
            ),
            const Positioned(
              bottom: -120,
              left: -80,
              child: _GlowCircle(size: 300, opacity: 0.10),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _routeController,
                builder: (context, _) {
                  return CustomPaint(
                    painter: _RoutePainter(progress: _routeController.value),
                  );
                },
              ),
            ),
            Center(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Image.asset(
                          'assets/images/kalex_logo.png',
                          width: 190,
                          fit: BoxFit.contain,
                        ),
                        const SizedBox(height: 42),
                        SizedBox(
                          width: 260,
                          height: 96,
                          child: AnimatedBuilder(
                            animation: _routeController,
                            builder: (context, _) {
                              return CustomPaint(
                                painter: _MiniRoutePainter(
                                  progress: _routeController.value,
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 30),
                        Text(
                          'Preparando tu ruta...',
                          textAlign: TextAlign.center,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        const SizedBox(height: 18),
                        AnimatedBuilder(
                          animation: _dotsController,
                          builder: (context, _) {
                            return _LoadingDots(progress: _dotsController.value);
                          },
                        ),
                      ],
                    ),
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

class _MiniRoutePainter extends CustomPainter {
  const _MiniRoutePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(12, size.height * 0.68)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.12,
        size.width * 0.48,
        size.height * 0.92,
        size.width * 0.68,
        size.height * 0.34,
      )
      ..cubicTo(
        size.width * 0.78,
        size.height * 0.04,
        size.width * 0.9,
        size.height * 0.22,
        size.width - 14,
        size.height * 0.18,
      );

    final metric = path.computeMetrics().first;
    final visiblePath = metric.extractPath(0, metric.length * progress);

    final basePaint = Paint()
      ..color = Colors.white.withOpacity(0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final activePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, basePaint);
    canvas.drawPath(visiblePath, activePaint);

    for (final offset in [0.0, 0.48, 1.0]) {
      final tangent = metric.getTangentForOffset(metric.length * offset);
      if (tangent == null) continue;
      canvas.drawCircle(tangent.position, 6, Paint()..color = Colors.white);
      canvas.drawCircle(
        tangent.position,
        11,
        Paint()..color = Colors.white.withOpacity(0.14),
      );
    }

    final tangent = metric.getTangentForOffset(metric.length * progress);
    if (tangent == null) return;

    canvas.save();
    canvas.translate(tangent.position.dx, tangent.position.dy);
    canvas.rotate(tangent.angle);
    final truckPaint = Paint()..color = Colors.white;
    final windowPaint = Paint()..color = const Color(0xFF6663E9);
    final body = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-15, -9, 22, 16),
      const Radius.circular(4),
    );
    final cabin = RRect.fromRectAndRadius(
      const Rect.fromLTWH(6, -6, 12, 13),
      const Radius.circular(3),
    );
    canvas.drawRRect(body, truckPaint);
    canvas.drawRRect(cabin, truckPaint);
    canvas.drawRect(const Rect.fromLTWH(9, -4, 5, 5), windowPaint);
    canvas.drawCircle(const Offset(-7, 9), 3, truckPaint);
    canvas.drawCircle(const Offset(11, 9), 3, truckPaint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MiniRoutePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _RoutePainter extends CustomPainter {
  const _RoutePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;

    for (var index = 0; index < 5; index++) {
      final y = size.height * (0.14 + index * 0.18);
      final path = Path()
        ..moveTo(-40, y)
        ..cubicTo(
          size.width * 0.22,
          y - 48,
          size.width * 0.5,
          y + 52,
          size.width + 40,
          y - 12,
        );
      canvas.drawPath(path, paint);
    }

    final pulsePaint = Paint()..color = Colors.white.withOpacity(0.10);
    final angle = progress * math.pi * 2;
    final pulse = Offset(
      size.width * (0.5 + math.cos(angle) * 0.36),
      size.height * (0.5 + math.sin(angle) * 0.22),
    );
    canvas.drawCircle(pulse, 34, pulsePaint);
  }

  @override
  bool shouldRepaint(covariant _RoutePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

class _LoadingDots extends StatelessWidget {
  const _LoadingDots({required this.progress});

  final double progress;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final phase = (progress + index * 0.18) % 1;
        final opacity = 0.28 + (math.sin(phase * math.pi) * 0.72);
        final lift = math.sin(phase * math.pi) * 5;

        return Transform.translate(
          offset: Offset(0, -lift),
          child: Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(opacity),
              shape: BoxShape.circle,
            ),
          ),
        );
      }),
    );
  }
}

class _GlowCircle extends StatelessWidget {
  const _GlowCircle({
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
        color: Colors.white.withOpacity(opacity),
      ),
    );
  }
}
