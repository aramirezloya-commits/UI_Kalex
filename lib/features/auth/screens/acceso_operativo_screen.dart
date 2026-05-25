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
    return Scaffold(
      appBar: AppBar(title: const Text('KALEX RUTA')),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Text(
                    'Acceso operativo',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  const Text('Ingresa el PIN para continuar.'),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _pinController,
                    decoration: const InputDecoration(
                      labelText: 'PIN',
                      border: OutlineInputBorder(),
                    ),
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onSubmitted: (_) => _validando ? null : _validarPin(),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: _validando ? null : _validarPin,
                    child: Text(_validando ? 'Validando...' : 'Entrar'),
                  ),
                ],
              ),
      ),
    );
  }
}