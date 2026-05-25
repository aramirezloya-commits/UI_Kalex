import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/models/configuracion_negocio_model.dart';
import 'package:kalex_ruta/data/repositories/configuracion_repository.dart';
import 'package:kalex_ruta/data/repositories/configuracion_sistema_repository.dart';
import 'package:kalex_ruta/data/repositories/pin_repository.dart';

class ConfiguracionNegocioScreen extends StatefulWidget {
  const ConfiguracionNegocioScreen({super.key});

  @override
  State<ConfiguracionNegocioScreen> createState() =>
      _ConfiguracionNegocioScreenState();
}

class _ConfiguracionNegocioScreenState
    extends State<ConfiguracionNegocioScreen> {
  final _formKey = GlobalKey<FormState>();
  final _repository = ConfiguracionRepository();
  final _sistemaRepository = ConfiguracionSistemaRepository();
  final _pinRepository = PinRepository();
  final _nombreController = TextEditingController();
  final _rfcController = TextEditingController();
  final _telefonoController = TextEditingController();
  final _direccionController = TextEditingController();
  final _mensajeController = TextEditingController();
  final _nombreRutaController = TextEditingController();
  final _monedaController = TextEditingController();

  ConfiguracionNegocioModel? _configuracionActual;
  String _modoInventario = ConfiguracionSistemaRepository.modoControlado;
  bool _usarPassword = true;
  bool _corteSoloPatron = true;
  bool _cargando = true;
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargarConfiguracion();
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _rfcController.dispose();
    _telefonoController.dispose();
    _direccionController.dispose();
    _mensajeController.dispose();
    _nombreRutaController.dispose();
    _monedaController.dispose();
    super.dispose();
  }

  Future<void> _cargarConfiguracion() async {
    final configuracion = await _repository.obtenerConfiguracion();
    await _sistemaRepository.asegurarConfiguracionesPorDefecto();
    final modoInventario = await _sistemaRepository.obtenerModoInventario();
    final usarPassword = await _sistemaRepository.usaPassword();
    final corteSoloPatron = await _sistemaRepository.corteSoloPatron();

    if (!mounted) {
      return;
    }

    setState(() {
      _configuracionActual = configuracion;
      _nombreController.text = configuracion.nombreNegocio;
      _rfcController.text = configuracion.rfc ?? '';
      _telefonoController.text = configuracion.telefono ?? '';
      _direccionController.text = configuracion.direccion ?? '';
      _mensajeController.text = configuracion.mensajeTicket;
      _nombreRutaController.text = configuracion.nombreRuta ?? '';
      _monedaController.text = configuracion.moneda;
      _modoInventario = modoInventario;
      _usarPassword = usarPassword;
      _corteSoloPatron = corteSoloPatron;
      _cargando = false;
    });
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _guardando = true;
    });

    try {
      final configuracion = ConfiguracionNegocioModel(
        nombreNegocio: _nombreController.text.trim(),
        rfc: _limpiarOpcional(_rfcController.text),
        telefono: _limpiarOpcional(_telefonoController.text),
        direccion: _limpiarOpcional(_direccionController.text),
        mensajeTicket: _mensajeController.text.trim(),
        nombreRuta: _limpiarOpcional(_nombreRutaController.text),
        moneda: _monedaController.text.trim().isEmpty
            ? r'$'
            : _monedaController.text.trim(),
        adminPin: _configuracionActual?.adminPin ?? '1234',
      );

      await _repository.guardarConfiguracion(configuracion);
      await _sistemaRepository.actualizarConfiguracion(
        ConfiguracionSistemaRepository.claveModoInventario,
        _modoInventario,
      );
      await _sistemaRepository.actualizarConfiguracion(
        ConfiguracionSistemaRepository.claveUsarPassword,
        _usarPassword ? '1' : '0',
      );
      await _sistemaRepository.actualizarConfiguracion(
        ConfiguracionSistemaRepository.claveCorteSoloPatron,
        _corteSoloPatron ? '1' : '0',
      );

      _configuracionActual = configuracion;
      _mostrarMensaje('Configuracion guardada correctamente');
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  String? _limpiarOpcional(String value) {
    final limpio = value.trim();

    return limpio.isEmpty ? null : limpio;
  }

  String? _validarRequerido(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Campo requerido';
    }

    return null;
  }

  void _mostrarMensaje(String mensaje) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  Future<void> _cambiarPinOperativo() async {
    final nuevoPin = await showDialog<String>(
      context: context,
      builder: (context) {
        return const _CambiarPinDialog(
          title: 'Cambiar PIN operativo',
          requierePinActual: false,
        );
      },
    );

    if (nuevoPin == null) {
      return;
    }

    try {
      await _pinRepository.actualizarPinOperativo(nuevoPin);
      _mostrarMensaje('PIN operativo actualizado correctamente');
    } catch (error) {
      _mostrarMensaje('No se pudo actualizar el PIN operativo: $error');
    }
  }

  Future<void> _cambiarPinAdmin() async {
    final resultado = await showDialog<_CambiarPinResult>(
      context: context,
      builder: (context) {
        return const _CambiarPinDialog(
          title: 'Cambiar PIN administrador',
          requierePinActual: true,
        );
      },
    );

    if (resultado == null) {
      return;
    }

    final pinActualValido = await _pinRepository.validarPinAdmin(
      resultado.pinActual ?? '',
    );

    if (!pinActualValido) {
      _mostrarMensaje('El PIN administrador actual no es correcto');
      return;
    }

    try {
      await _pinRepository.actualizarPinAdmin(resultado.nuevoPin);
      _mostrarMensaje('PIN administrador actualizado correctamente');
    } catch (error) {
      _mostrarMensaje('No se pudo actualizar el PIN administrador: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuracion del negocio')),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nombreController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre del negocio',
                            border: OutlineInputBorder(),
                          ),
                          validator: _validarRequerido,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _rfcController,
                          decoration: const InputDecoration(
                            labelText: 'RFC',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _telefonoController,
                          decoration: const InputDecoration(
                            labelText: 'Telefono',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _direccionController,
                          decoration: const InputDecoration(
                            labelText: 'Direccion',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _mensajeController,
                          decoration: const InputDecoration(
                            labelText: 'Mensaje del ticket',
                            border: OutlineInputBorder(),
                          ),
                          validator: _validarRequerido,
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _nombreRutaController,
                          decoration: const InputDecoration(
                            labelText: 'Nombre de ruta',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _monedaController,
                          decoration: const InputDecoration(
                            labelText: 'Moneda',
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 8),
                        Text(
                          'Configuracion del sistema',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<String>(
                          initialValue: _modoInventario,
                          decoration: const InputDecoration(
                            labelText: 'Modo de inventario',
                            border: OutlineInputBorder(),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value:
                                  ConfiguracionSistemaRepository.modoControlado,
                              child: Text('Controlado'),
                            ),
                            DropdownMenuItem(
                              value: ConfiguracionSistemaRepository
                                  .modoSinInventario,
                              child: Text('Sin inventario'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value == null) {
                              return;
                            }

                            setState(() {
                              _modoInventario = value;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Usar password'),
                          value: _usarPassword,
                          onChanged: (value) {
                            setState(() {
                              _usarPassword = value;
                            });
                          },
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Corte solo patron/admin'),
                          value: _corteSoloPatron,
                          onChanged: (value) {
                            setState(() {
                              _corteSoloPatron = value;
                            });
                          },
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: _cambiarPinOperativo,
                          child: const Text('Cambiar PIN operativo'),
                        ),
                        const SizedBox(height: 8),
                        OutlinedButton(
                          onPressed: _cambiarPinAdmin,
                          child: const Text('Cambiar PIN administrador'),
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          onPressed: _guardando ? null : _guardar,
                          child: Text(
                            _guardando
                                ? 'Guardando...'
                                : 'Guardar configuracion',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _CambiarPinDialog extends StatefulWidget {
  const _CambiarPinDialog({
    required this.title,
    required this.requierePinActual,
  });

  final String title;
  final bool requierePinActual;

  @override
  State<_CambiarPinDialog> createState() => _CambiarPinDialogState();
}

class _CambiarPinDialogState extends State<_CambiarPinDialog> {
  final _formKey = GlobalKey<FormState>();
  final _pinActualController = TextEditingController();
  final _nuevoPinController = TextEditingController();
  final _confirmarPinController = TextEditingController();

  @override
  void dispose() {
    _pinActualController.dispose();
    _nuevoPinController.dispose();
    _confirmarPinController.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_nuevoPinController.text.trim() !=
        _confirmarPinController.text.trim()) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Los PIN no coinciden')));
      return;
    }

    if (widget.requierePinActual) {
      Navigator.of(context).pop(
        _CambiarPinResult(
          pinActual: _pinActualController.text.trim(),
          nuevoPin: _nuevoPinController.text.trim(),
        ),
      );
      return;
    }

    Navigator.of(context).pop(_nuevoPinController.text.trim());
  }

  String? _validarPin(String? value) {
    final pin = value?.trim() ?? '';

    if (pin.isEmpty) {
      return 'Ingresa el PIN';
    }

    if (pin.length < 4) {
      return 'El PIN debe tener al menos 4 caracteres';
    }

    if (!RegExp(r'^\d+$').hasMatch(pin)) {
      return 'El PIN solo debe contener numeros';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.requierePinActual) ...[
                TextFormField(
                  controller: _pinActualController,
                  decoration: const InputDecoration(
                    labelText: 'PIN administrador actual',
                  ),
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  validator: _validarPin,
                ),
                const SizedBox(height: 12),
              ],
              TextFormField(
                controller: _nuevoPinController,
                decoration: const InputDecoration(labelText: 'Nuevo PIN'),
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _validarPin,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _confirmarPinController,
                decoration: const InputDecoration(
                  labelText: 'Confirmar nuevo PIN',
                ),
                obscureText: true,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _validarPin,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _guardar, child: const Text('Guardar')),
      ],
    );
  }
}

class _CambiarPinResult {
  const _CambiarPinResult({this.pinActual, required this.nuevoPin});

  final String? pinActual;
  final String nuevoPin;
}
