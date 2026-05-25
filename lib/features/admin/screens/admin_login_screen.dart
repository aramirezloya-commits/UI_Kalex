import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/repositories/configuracion_sistema_repository.dart';
import 'package:kalex_ruta/data/repositories/pin_repository.dart';
import 'package:kalex_ruta/routes/app_routes.dart';

class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _configuracionSistemaRepository = ConfiguracionSistemaRepository();
  final _pinRepository = PinRepository();
  final _pinController = TextEditingController();
  bool _usarPassword = true;
  bool _validando = false;

  @override
  void initState() {
    super.initState();
    _cargarConfiguracionSistema();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _cargarConfiguracionSistema() async {
    final usarPassword = await _configuracionSistemaRepository.usaPassword();

    if (!mounted) {
      return;
    }

    setState(() {
      _usarPassword = usarPassword;
    });
  }

  Future<void> _entrar() async {
    setState(() {
      _validando = true;
    });

    try {
      final valido = await _pinRepository.validarPinAdmin(_pinController.text);

      if (!mounted) {
        return;
      }

      if (valido) {
        Navigator.of(context).pushReplacementNamed(AppRoutes.admin);
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('NIP incorrecto')));
      }
    } finally {
      if (mounted) {
        setState(() {
          _validando = false;
        });
      }
    }
  }

  void _cancelar() {
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Acceso Admin')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Acceso Admin',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            if (!_usarPassword) ...[
              const Text(
                'El acceso operativo no usa password. El panel Admin conserva PIN.',
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _pinController,
              decoration: const InputDecoration(
                labelText: 'NIP',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSubmitted: (_) => _validando ? null : _entrar(),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _validando ? null : _entrar,
              child: Text(_validando ? 'Validando...' : 'Entrar'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _validando ? null : _cancelar,
              child: const Text('Cancelar'),
            ),
          ],
        ),
      ),
    );
  }
}
