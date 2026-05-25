import 'package:flutter/material.dart';

import 'configuracion_servidor_screen.dart';
import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:kalex_ruta/data/models/configuracion_impresora_model.dart';
import 'package:kalex_ruta/data/repositories/configuracion_impresora_repository.dart';
import 'package:kalex_ruta/features/ticket/services/printer_service.dart';
import 'package:kalex_ruta/routes/app_routes.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final _configuracionImpresoraRepository = ConfiguracionImpresoraRepository();
  final _printerService = PrinterService();

  List<BluetoothInfo> _impresoras = [];
  BluetoothInfo? _impresoraSeleccionada;
  ConfiguracionImpresoraModel? _impresoraGuardada;
  bool _limpiando = false;
  bool _buscandoImpresoras = false;
  bool _imprimiendoPrueba = false;

  @override
  void initState() {
    super.initState();
    _cargarImpresoraGuardada();
  }

  Future<void> _cargarImpresoraGuardada() async {
    final impresora = await _configuracionImpresoraRepository
        .obtenerImpresoraGuardada();

    if (!mounted) {
      return;
    }

    setState(() {
      _impresoraGuardada = impresora;
    });
  }

  Future<void> _confirmarLimpieza() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Borrar datos de prueba'),
          content: const Text(
            'Se borraran productos, clientes, ventas, rutas, abonos, historial y cortes. '
            'La configuracion del negocio se conservara.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Borrar datos'),
            ),
          ],
        );
      },
    );

    if (confirmar == true) {
      await _limpiarDatos();
    }
  }

  Future<void> _limpiarDatos() async {
    setState(() {
      _limpiando = true;
    });

    try {
      await AppDatabase.instance.clearAllData();

      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Datos borrados correctamente. La app quedo lista para nuevas pruebas.',
          ),
        ),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudieron borrar los datos: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _limpiando = false;
        });
      }
    }
  }

  Future<void> _buscarImpresoras() async {
    setState(() {
      _buscandoImpresoras = true;
    });

    try {
      final bluetoothActivo = await _printerService.isBluetoothAvailable();

      if (!bluetoothActivo) {
        _mostrarMensaje('Bluetooth no esta encendido o disponible.');
        return;
      }

      final impresoras = await _printerService.getPairedDevices();

      if (!mounted) {
        return;
      }

      setState(() {
        _impresoras = impresoras;
        _impresoraSeleccionada = impresoras.isEmpty ? null : impresoras.first;
      });

      if (_impresoraSeleccionada != null) {
        _printerService.selectPrinter(_impresoraSeleccionada!);
      }

      if (impresoras.isEmpty) {
        _mostrarMensaje('No se encontraron impresoras emparejadas.');
      } else {
        _mostrarMensaje('Selecciona una impresora para probar.');
      }
    } catch (error) {
      _mostrarMensaje('No se pudieron buscar impresoras: $error');
    } finally {
      if (mounted) {
        setState(() {
          _buscandoImpresoras = false;
        });
      }
    }
  }

  Future<void> _imprimirPrueba() async {
    final impresora = _impresoraSeleccionada;

    if (impresora == null && _impresoraGuardada == null) {
      _mostrarMensaje('Selecciona o guarda una impresora predeterminada.');
      return;
    }

    setState(() {
      _imprimiendoPrueba = true;
    });

    try {
      final impreso = await _printerService.printTest(impresora);

      _mostrarMensaje(
        impreso
            ? 'Prueba enviada a la impresora.'
            : 'No se pudo imprimir la prueba.',
      );
    } catch (error) {
      _mostrarMensaje('Error al imprimir prueba: $error');
    } finally {
      if (mounted) {
        setState(() {
          _imprimiendoPrueba = false;
        });
      }
    }
  }

  Future<void> _guardarImpresoraPredeterminada() async {
    final impresora = _impresoraSeleccionada;

    if (impresora == null) {
      _mostrarMensaje('Selecciona una impresora emparejada.');
      return;
    }

    await _configuracionImpresoraRepository.guardarImpresora(
      nombre: impresora.name,
      direccion: impresora.macAdress,
    );
    _printerService.selectPrinter(impresora);
    await _cargarImpresoraGuardada();
    _mostrarMensaje('Impresora predeterminada guardada.');
  }

  Future<void> _eliminarImpresoraPredeterminada() async {
    await _configuracionImpresoraRepository.eliminarImpresoraGuardada();
    await _cargarImpresoraGuardada();
    _mostrarMensaje('Impresora predeterminada eliminada.');
  }

  void _mostrarMensaje(String mensaje) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        icon: const Icon(Icons.cloud_outlined),
        label: const Text('Servidor'),
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const ConfiguracionServidorScreen(),
            ),
          );
        },
      ),
      appBar: AppBar(title: const Text('Admin')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Admin', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 8),
            const Text(
              'Herramientas internas para pruebas y mantenimiento local.',
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.productos);
              },
              child: const Text('Productos'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.clientes);
              },
              child: const Text('Clientes'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(
                  context,
                ).pushNamed(AppRoutes.historialReposiciones);
              },
              child: const Text('Historial de reposiciones'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.configuracionNegocio);
              },
              child: const Text('Configuracion del negocio'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.cambiarNip);
              },
              child: const Text('Cambiar PIN'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _limpiando ? null : _confirmarLimpieza,
              child: Text(
                _limpiando ? 'Borrando datos...' : 'Borrar datos de prueba',
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Prueba de impresora',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text('Impresora predeterminada'),
                    const SizedBox(height: 8),
                    if (_impresoraGuardada == null)
                      const Text('No hay impresora predeterminada')
                    else ...[
                      Text(_impresoraGuardada!.nombreImpresora ?? '-'),
                      Text(_impresoraGuardada!.direccionImpresora ?? '-'),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _buscandoImpresoras ? null : _buscarImpresoras,
              child: Text(
                _buscandoImpresoras
                    ? 'Buscando...'
                    : 'Buscar impresoras emparejadas',
              ),
            ),
            if (_impresoras.isNotEmpty) ...[
              const SizedBox(height: 12),
              DropdownButtonFormField<BluetoothInfo>(
                initialValue: _impresoraSeleccionada,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Impresora',
                  border: OutlineInputBorder(),
                ),
                selectedItemBuilder: (context) {
                  return _impresoras.map((impresora) {
                    return Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        impresora.name,
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList();
                },
                items: _impresoras.map((impresora) {
                  return DropdownMenuItem(
                    value: impresora,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(impresora.name, overflow: TextOverflow.ellipsis),
                        Text(
                          impresora.macAdress,
                          style: Theme.of(context).textTheme.bodySmall,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  );
                }).toList(),
                onChanged: (impresora) {
                  setState(() {
                    _impresoraSeleccionada = impresora;
                  });

                  if (impresora != null) {
                    _printerService.selectPrinter(impresora);
                  }
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _guardarImpresoraPredeterminada,
                child: const Text('Guardar como predeterminada'),
              ),
            ],
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: _impresoraGuardada == null
                  ? null
                  : _eliminarImpresoraPredeterminada,
              child: const Text('Eliminar impresora predeterminada'),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _imprimiendoPrueba ? null : _imprimirPrueba,
              child: Text(
                _imprimiendoPrueba ? 'Imprimiendo...' : 'Imprimir prueba',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
