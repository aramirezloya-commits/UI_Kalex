import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/repositories/configuracion_sistema_repository.dart';
import 'package:kalex_ruta/data/repositories/pin_repository.dart';
import 'package:kalex_ruta/routes/app_routes.dart';

class AccesoOperativoScreen extends StatefulWidget {
  const AccesoOperativoScreen({super.key});

  @override
  State<AccesoOperativoScreen> createState() => _AccesoOperativoScreenState();
}

class _AccesoOperativoScreenState extends State<AccesoOperativoScreen> {
  final _configuracionSistemaRepository = ConfiguracionSistemaRepository();
  final _pinRepository = PinRepository();
  final _pinController = TextEditingController();

  bool _cargando = true;
  bool _validando = false;

  @override
  void initState() {
    super.initState();
    _resolverAccesoInicial();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _resolverAccesoInicial() async {
    final usarPassword = await _configuracionSistemaRepository.usaPassword();

    if (!mounted) return;

    if (!usarPassword) {
      _abrirInicioOperativo();
      return;
    }

    setState(() {
      _cargando = false;
    });
  }

  Future<void> _validarPin() async {
    setState(() {
      _validando = true;
    });

    try {
      final valido = await _pinRepository.validarPinOperativo(
        _pinController.text,
      );

      if (!mounted) return;

      if (valido) {
        _abrirInicioOperativo();
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PIN incorrecto')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _validando = false;
        });
      }
    }
  }

  void _abrirInicioOperativo() {
    Navigator.of(context).pushReplacementNamed(AppRoutes.menuOperativo);
  }

  @override
  Widget build(BuildContext context) {
    const primaryPurple = Color(0xFF6663E9);
    const softPurple = Color(0xFF817EF2);
    const deepText = Color(0xFF22233C);

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FF),
      body: SafeArea(
        child: _cargando
            ? const Center(
                child: CircularProgressIndicator(color: primaryPurple),
              )
            : Stack(
                children: [
                  const Positioned.fill(child: _AccesoOperativoDecor()),
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: 300,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(42),
                        ),
                        gradient: const LinearGradient(
                          colors: [
                            Color(0xFF4F4BD2),
                            Color(0xFF6663E9),
                            Color(0xFF8784F3),
                          ],
                          stops: [0.0, 0.58, 1.0],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: primaryPurple.withOpacity(0.26),
                            blurRadius: 46,
                            spreadRadius: -18,
                            offset: const Offset(0, 28),
                          ),
                        ],
                      ),
                      child: const ClipRRect(
                        borderRadius: BorderRadius.vertical(
                          bottom: Radius.circular(42),
                        ),
                        child: CustomPaint(
                          painter: _AccesoOperativoHeroPainter(),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 272,
                    left: 0,
                    right: 0,
                    height: 58,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFFF7F6FF).withOpacity(0),
                              const Color(0xFFF7F6FF).withOpacity(0.58),
                              const Color(0xFFF7F6FF),
                            ],
                            stops: const [0.0, 0.72, 1.0],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                        ),
                      ),
                    ),
                  ),
                  ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      SizedBox(
                        height: 338,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.14),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.24),
                                      ),
                                    ),
                                    child: IconButton(
                                      onPressed: () => Navigator.of(context)
                                          .pushReplacementNamed(
                                        AppRoutes.welcome,
                                      ),
                                      icon: const Icon(
                                        Icons.arrow_back_ios_new_rounded,
                                        size: 17,
                                      ),
                                      color: Colors.white,
                                      padding: EdgeInsets.zero,
                                    ),
                                  ),
                                  const Spacer(),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 9,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.13),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.20),
                                      ),
                                    ),
                                    child: const Text(
                                      'KALEX RUTA',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 1.8,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 52),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.16),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.22),
                                  ),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified_user_outlined,
                                      color: Colors.white,
                                      size: 15,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Acceso seguro',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Acceso\noperativo',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 38,
                                  fontWeight: FontWeight.w900,
                                  height: 0.96,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Ingresa el PIN para continuar.',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.90),
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  height: 1.35,
                                  shadows: [
                                    Shadow(
                                      color: Color(0xFF343069)
                                          .withOpacity(0.18),
                                      blurRadius: 10,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                              ),
                              const Spacer(),
                              const SizedBox(height: 18),
                            ],
                          ),
                        ),
                      ),
                      Transform.translate(
                        offset: const Offset(0, -20),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Container(
                                padding:
                                    const EdgeInsets.fromLTRB(18, 18, 18, 17),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.white.withOpacity(0.98),
                                      const Color(0xFFFBFAFF)
                                          .withOpacity(0.94),
                                    ],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(34),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.94),
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF2D2A68)
                                          .withOpacity(0.13),
                                      blurRadius: 52,
                                      spreadRadius: -16,
                                      offset: const Offset(0, 30),
                                    ),
                                    BoxShadow(
                                      color: primaryPurple.withOpacity(0.045),
                                      blurRadius: 18,
                                      spreadRadius: -8,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          width: 48,
                                          height: 48,
                                          decoration: BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                primaryPurple.withOpacity(0.12),
                                                softPurple.withOpacity(0.055),
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            border: Border.all(
                                              color: primaryPurple
                                                  .withOpacity(0.07),
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.hub_outlined,
                                            color: primaryPurple,
                                            size: 24,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              const Text(
                                                'Centro operativo',
                                                style: TextStyle(
                                                  color: deepText,
                                                  fontSize: 15,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                'Validacion de acceso',
                                                style: TextStyle(
                                                  color:
                                                      deepText.withOpacity(0.52),
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        Container(
                                          width: 10,
                                          height: 10,
                                          decoration: const BoxDecoration(
                                            color: Color(0xFF3EDC9A),
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 20),
                                    Container(
                                      decoration: BoxDecoration(
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFFF7F6FF),
                                            Color(0xFFF2F1FF),
                                          ],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                          color:
                                              primaryPurple.withOpacity(0.075),
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: primaryPurple
                                                .withOpacity(0.045),
                                            blurRadius: 18,
                                            spreadRadius: -10,
                                            offset: const Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: TextField(
                                        controller: _pinController,
                                        textAlign: TextAlign.center,
                                        textAlignVertical:
                                            TextAlignVertical.center,
                                        cursorColor: primaryPurple,
                                        cursorHeight: 18,
                                        style: const TextStyle(
                                          color: deepText,
                                          fontSize: 19,
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 4.6,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: 'PIN',
                                          hintStyle: TextStyle(
                                            color: deepText.withOpacity(0.28),
                                            fontSize: 13,
                                            fontWeight: FontWeight.w900,
                                            letterSpacing: 1.6,
                                          ),
                                          prefixIcon: Icon(
                                            Icons.lock_outline_rounded,
                                            color:
                                                primaryPurple.withOpacity(0.52),
                                            size: 19,
                                          ),
                                          prefixIconConstraints:
                                              const BoxConstraints(
                                            minWidth: 48,
                                            minHeight: 52,
                                          ),
                                          suffixIcon: Icon(
                                            Icons.fingerprint_rounded,
                                            color: deepText.withOpacity(0.20),
                                            size: 20,
                                          ),
                                          suffixIconConstraints:
                                              const BoxConstraints(
                                            minWidth: 48,
                                            minHeight: 52,
                                          ),
                                          border: InputBorder.none,
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                            horizontal: 18,
                                            vertical: 16,
                                          ),
                                        ),
                                        obscureText: true,
                                        keyboardType: TextInputType.number,
                                        inputFormatters: [
                                          FilteringTextInputFormatter
                                              .digitsOnly,
                                        ],
                                        onSubmitted: (_) =>
                                            _validando ? null : _validarPin(),
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    Container(
                                      height: 54,
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(22),
                                        gradient: const LinearGradient(
                                          colors: [
                                            Color(0xFF8582F4),
                                            Color(0xFF6663E9),
                                            Color(0xFF5754D3),
                                          ],
                                          stops: [0.0, 0.52, 1.0],
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: primaryPurple
                                                .withOpacity(0.22),
                                            blurRadius: 34,
                                            spreadRadius: -9,
                                            offset: const Offset(0, 18),
                                          ),
                                          BoxShadow(
                                            color: Colors.white
                                                .withOpacity(0.16),
                                            blurRadius: 10,
                                            spreadRadius: -4,
                                            offset: const Offset(0, -2),
                                          ),
                                        ],
                                      ),
                                      child: FilledButton.icon(
                                        onPressed:
                                            _validando ? null : _validarPin,
                                        style: FilledButton.styleFrom(
                                          backgroundColor: Colors.transparent,
                                          disabledBackgroundColor:
                                              Colors.transparent,
                                          shadowColor: Colors.transparent,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(22),
                                          ),
                                        ),
                                        icon: Icon(
                                          _validando
                                              ? Icons.hourglass_top_rounded
                                              : Icons.arrow_forward_rounded,
                                          size: 20,
                                        ),
                                        label: Text(
                                          _validando
                                              ? 'Validando...'
                                              : 'Entrar',
                                          style: const TextStyle(
                                            fontSize: 15.5,
                                            fontWeight: FontWeight.w900,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 22),
                              Center(
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.shield_outlined,
                                      color: primaryPurple.withOpacity(0.52),
                                      size: 17,
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        'Acceso exclusivo para personal operativo autorizado.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          color: deepText.withOpacity(0.46),
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}

class _AccesoOperativoDecor extends StatelessWidget {
  const _AccesoOperativoDecor();

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _AccesoOperativoDecorPainter(),
      child: const SizedBox.expand(),
    );
  }
}

class _AccesoOperativoDecorPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const primaryPurple = Color(0xFF6663E9);
    final circlePaint = Paint()..style = PaintingStyle.fill;

    circlePaint.color = primaryPurple.withOpacity(0.028);
    canvas.drawCircle(
      Offset(size.width * 0.93, size.height * 0.50),
      96,
      circlePaint,
    );

    circlePaint.color = const Color(0xFF49C8B7).withOpacity(0.024);
    canvas.drawCircle(
      Offset(size.width * 0.00, size.height * 0.70),
      62,
      circlePaint,
    );

    circlePaint.color = const Color(0xFFFFC15E).withOpacity(0.030);
    canvas.drawCircle(
      Offset(size.width * 0.84, size.height * 0.91),
      64,
      circlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AccesoOperativoHeroPainter extends CustomPainter {
  const _AccesoOperativoHeroPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final atmospherePaint = Paint()..style = PaintingStyle.fill;
    atmospherePaint.color = Colors.white.withOpacity(0.055);
    canvas.drawCircle(
      Offset(size.width * 0.88, size.height * 0.16),
      76,
      atmospherePaint,
    );

    atmospherePaint.color = Colors.white.withOpacity(0.035);
    canvas.drawCircle(
      Offset(size.width * 0.08, size.height * 0.66),
      92,
      atmospherePaint,
    );

    final routePaint = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..strokeCap = StrokeCap.round;

    final secondaryRoutePaint = Paint()
      ..color = Colors.white.withOpacity(0.075)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;

    final route = Path()
      ..moveTo(size.width * 0.06, size.height * 0.30)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.16,
        size.width * 0.50,
        size.height * 0.40,
        size.width * 0.90,
        size.height * 0.22,
      )
      ..moveTo(size.width * 0.08, size.height * 0.74)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.56,
        size.width * 0.62,
        size.height * 0.88,
        size.width * 0.92,
        size.height * 0.58,
      );

    canvas.drawPath(route, routePaint);

    final secondaryRoute = Path()
      ..moveTo(size.width * 0.22, size.height * 0.18)
      ..cubicTo(
        size.width * 0.42,
        size.height * 0.10,
        size.width * 0.56,
        size.height * 0.26,
        size.width * 0.72,
        size.height * 0.18,
      )
      ..moveTo(size.width * 0.18, size.height * 0.86)
      ..cubicTo(
        size.width * 0.46,
        size.height * 0.76,
        size.width * 0.60,
        size.height * 0.94,
        size.width * 0.88,
        size.height * 0.80,
      );

    canvas.drawPath(secondaryRoute, secondaryRoutePaint);

    final nodePaint = Paint()..style = PaintingStyle.fill;
    final glowPaint = Paint()..style = PaintingStyle.fill;
    final nodes = [
      Offset(size.width * 0.18, size.height * 0.24),
      Offset(size.width * 0.58, size.height * 0.34),
      Offset(size.width * 0.84, size.height * 0.20),
      Offset(size.width * 0.36, size.height * 0.66),
      Offset(size.width * 0.78, size.height * 0.62),
    ];

    for (final node in nodes) {
      glowPaint.color = Colors.white.withOpacity(0.09);
      nodePaint.color = Colors.white.withOpacity(0.72);
      canvas.drawCircle(node, 7.5, glowPaint);
      canvas.drawCircle(node, 2.4, nodePaint);
    }

    final panelPaint = Paint()..style = PaintingStyle.fill;
    panelPaint.color = Colors.white.withOpacity(0.065);
    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.67, size.height * 0.36, 74, 54),
      const Radius.circular(18),
    );
    canvas.drawRRect(rect, panelPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
