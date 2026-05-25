import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/repositories/configuracion_repository.dart';

class CambiarNipScreen extends StatefulWidget {
  const CambiarNipScreen({super.key});

  @override
  State<CambiarNipScreen> createState() => _CambiarNipScreenState();
}

class _CambiarNipScreenState extends State<CambiarNipScreen> {
  final _repository = ConfiguracionRepository();
  final _nipActualController = TextEditingController();
  final _nuevoNipController = TextEditingController();
  final _confirmarNipController = TextEditingController();
  bool _guardando = false;

  @override
  void dispose() {
    _nipActualController.dispose();
    _nuevoNipController.dispose();
    _confirmarNipController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final nipActual = _nipActualController.text.trim();
    final nuevoNip = _nuevoNipController.text.trim();
    final confirmarNip = _confirmarNipController.text.trim();

    if (nuevoNip.isEmpty) {
      _mostrarMensaje('El nuevo NIP no puede estar vacio.');
      return;
    }

    if (nuevoNip.length < 4) {
      _mostrarMensaje('El nuevo NIP debe tener al menos 4 digitos.');
      return;
    }

    if (nuevoNip != confirmarNip) {
      _mostrarMensaje('La confirmacion no coincide con el nuevo NIP.');
      return;
    }

    setState(() {
      _guardando = true;
    });

    try {
      final nipActualValido = await _repository.validarAdminPin(nipActual);

      if (!mounted) {
        return;
      }

      if (!nipActualValido) {
        _mostrarMensaje('El NIP actual es incorrecto.');
        return;
      }

      await _repository.actualizarAdminPin(nuevoNip);

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('NIP actualizado correctamente')),
      );
      Navigator.of(context).pop();
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  void _mostrarMensaje(String mensaje) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cambiar NIP de Admin'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _nipActualController,
              decoration: const InputDecoration(
                labelText: 'NIP actual',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _nuevoNipController,
              decoration: const InputDecoration(
                labelText: 'Nuevo NIP',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _confirmarNipController,
              decoration: const InputDecoration(
                labelText: 'Confirmar nuevo NIP',
                border: OutlineInputBorder(),
              ),
              obscureText: true,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _guardando ? null : _guardar,
              child: Text(_guardando ? 'Guardando...' : 'Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
