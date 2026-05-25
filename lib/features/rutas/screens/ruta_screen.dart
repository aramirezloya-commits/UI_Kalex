import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/models/producto_model.dart';
import 'package:kalex_ruta/data/models/ruta_model.dart';
import 'package:kalex_ruta/data/repositories/configuracion_sistema_repository.dart';
import 'package:kalex_ruta/data/repositories/producto_repository.dart';
import 'package:kalex_ruta/data/repositories/ruta_repository.dart';

class RutaScreen extends StatefulWidget {
  const RutaScreen({super.key});

  @override
  State<RutaScreen> createState() => _RutaScreenState();
}

class _RutaScreenState extends State<RutaScreen> {
  final _repository = RutaRepository();
  final _productoRepository = ProductoRepository();
  final _configuracionSistemaRepository = ConfiguracionSistemaRepository();

  RutaModel? _rutaActiva;
  List<RutaModel> _rutas = [];
  Map<String, dynamic>? _resumenActivo;
  bool _cargando = true;
  bool _procesando = false;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
  }

  Future<void> _cargarDatos() async {
    setState(() {
      _cargando = true;
    });

    final rutaActiva = await _repository.obtenerRutaActiva();
    final rutas = await _repository.obtenerRutas();
    final resumenActivo = rutaActiva?.id == null
        ? null
        : await _repository.obtenerResumenRuta(rutaActiva!.id!);

    if (!mounted) {
      return;
    }

    setState(() {
      _rutaActiva = rutaActiva;
      _rutas = rutas;
      _resumenActivo = resumenActivo;
      _cargando = false;
    });
  }

  Future<void> _iniciarRuta() async {
    setState(() {
      _procesando = true;
    });

    try {
      final modoInventario = await _configuracionSistemaRepository
          .obtenerModoInventario();
      Map<int, int>? stockInicialPorProducto;

      if (modoInventario == ConfiguracionSistemaRepository.modoControlado) {
        final productos = await _productoRepository.obtenerProductosActivos();

        if (!mounted) {
          return;
        }

        if (productos.isEmpty) {
          _mostrarMensaje('Agrega productos activos antes de iniciar la ruta.');
          return;
        }

        stockInicialPorProducto = await _capturarStockInicial(productos);

        if (stockInicialPorProducto == null) {
          return;
        }
      }

      await _repository.iniciarRuta(
        stockInicialPorProducto: stockInicialPorProducto,
      );
      await _cargarDatos();
      _mostrarMensaje('Ruta iniciada correctamente');
    } catch (error) {
      _mostrarMensaje('No se pudo iniciar la ruta: $error');
    } finally {
      if (mounted) {
        setState(() {
          _procesando = false;
        });
      }
    }
  }

  Future<Map<int, int>?> _capturarStockInicial(
    List<ProductoModel> productos,
  ) async {
    return showDialog<Map<int, int>>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return _InventarioInicialRutaDialog(productos: productos);
      },
    );
  }

  Future<void> _confirmarCerrarRuta(RutaModel ruta) async {
    final rutaId = ruta.id;

    if (rutaId == null) {
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Cerrar ruta'),
          content: const Text(
            'Se cerrara la ruta activa y se generara el corte con las ventas asociadas.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Cerrar ruta'),
            ),
          ],
        );
      },
    );

    if (confirmar == true) {
      await _cerrarRuta(rutaId);
    }
  }

  Future<void> _cerrarRuta(int rutaId) async {
    setState(() {
      _procesando = true;
    });

    try {
      await _repository.cerrarRuta(rutaId);
      final rutas = await _repository.obtenerRutas();
      final rutaCerrada = rutas.firstWhere((ruta) => ruta.id == rutaId);
      final reporte = await _repository.obtenerReporteInventarioRuta(rutaId);

      if (!mounted) {
        return;
      }

      await _mostrarResumenCorte(rutaCerrada, reporte);
      await _cargarDatos();
    } catch (error) {
      _mostrarMensaje('No se pudo cerrar la ruta: $error');
    } finally {
      if (mounted) {
        setState(() {
          _procesando = false;
        });
      }
    }
  }

  Future<void> _verReporteInventario(RutaModel ruta) async {
    final rutaId = ruta.id;

    if (rutaId == null) {
      return;
    }

    final reporte = await _repository.obtenerReporteInventarioRuta(rutaId);

    if (!mounted) {
      return;
    }

    await _mostrarResumenCorte(ruta, reporte);
  }

  Future<void> _mostrarResumenCorte(
    RutaModel ruta,
    List<Map<String, dynamic>> reporte,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Corte ruta #${ruta.id ?? '-'}'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Inicio: ${_formatearFecha(ruta.fechaInicio)}'),
                  Text('Fin: ${_formatearFecha(ruta.fechaFin ?? '-')}'),
                  Text('Ventas: ${ruta.totalVentas}'),
                  const SizedBox(height: 8),
                  Text(
                    'Ventas',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text('Total vendido: \$${ruta.totalMonto.toStringAsFixed(2)}'),
                  Text('Efectivo: \$${ruta.totalEfectivo.toStringAsFixed(2)}'),
                  Text(
                    'Transferencia: \$${ruta.totalTransferencia.toStringAsFixed(2)}',
                  ),
                  Text('Credito: \$${ruta.totalCredito.toStringAsFixed(2)}'),
                  const SizedBox(height: 8),
                  Text(
                    'Cobranza',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  Text(
                    'Cobranza total: \$${ruta.totalCobranza.toStringAsFixed(2)}',
                  ),
                  Text(
                    'Cobranza efectivo: \$${ruta.totalCobranzaEfectivo.toStringAsFixed(2)}',
                  ),
                  Text(
                    'Cobranza transferencia: \$${ruta.totalCobranzaTransferencia.toStringAsFixed(2)}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total recibido: \$${ruta.totalCobrado.toStringAsFixed(2)}',
                  ),
                  const Divider(height: 24),
                  Text(
                    'Inventario',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (reporte.isEmpty)
                    const Text('No hay inventario registrado para esta ruta')
                  else
                    ...reporte.map(
                      (item) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        title: Text(item['nombre_producto'] as String),
                        subtitle: Text(
                          'Inicial: ${item['stock_inicial']} | '
                          'Vendido: ${item['cantidad_vendida']} | '
                          'Repuesto: ${item['cantidad_repuesta'] ?? 0} | '
                          'Final: ${item['stock_final']}',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cerrar'),
            ),
          ],
        );
      },
    );
  }

  void _mostrarMensaje(String mensaje) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  String _formatearFecha(String fecha) {
    final dateTime = DateTime.tryParse(fecha);

    if (dateTime == null) {
      return fecha;
    }

    return '${dateTime.day.toString().padLeft(2, '0')}/'
        '${dateTime.month.toString().padLeft(2, '0')}/'
        '${dateTime.year} '
        '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final rutaActiva = _rutaActiva;
    final totalVentas = _resumenActivo?['total_ventas'] as int? ?? 0;
    final totalMonto =
        (_resumenActivo?['total_monto'] as num? ?? 0).toDouble();
    final totalEfectivo =
        (_resumenActivo?['total_efectivo'] as num? ?? 0).toDouble();
    final totalTransferencia =
        (_resumenActivo?['total_transferencia'] as num? ?? 0).toDouble();
    final totalCredito =
        (_resumenActivo?['total_credito'] as num? ?? 0).toDouble();
    final totalCobrado =
        (_resumenActivo?['total_cobrado'] as num? ?? 0).toDouble();
    final totalCobranza =
        (_resumenActivo?['total_cobranza'] as num? ?? 0).toDouble();
    final totalCobranzaEfectivo =
        (_resumenActivo?['total_cobranza_efectivo'] as num? ?? 0).toDouble();
    final totalCobranzaTransferencia =
        (_resumenActivo?['total_cobranza_transferencia'] as num? ?? 0)
            .toDouble();
    final rutasCerradas = _rutas.where((ruta) => ruta.estado == 'cerrada');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ruta / Corte'),
        actions: [
          IconButton(
            onPressed: _cargarDatos,
            icon: const Icon(Icons.refresh),
            tooltip: 'Recargar',
          ),
        ],
      ),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  if (rutaActiva == null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'No hay ruta activa',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _procesando ? null : _iniciarRuta,
                              child: Text(
                                _procesando ? 'Iniciando...' : 'Iniciar ruta',
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Ruta activa #${rutaActiva.id ?? '-'}',
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Inicio: ${_formatearFecha(rutaActiva.fechaInicio)}',
                            ),
                            Text('Ventas acumuladas: $totalVentas'),
                            const SizedBox(height: 8),
                            Text(
                              'Ventas',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              'Total vendido hasta ahora: \$${totalMonto.toStringAsFixed(2)}',
                            ),
                            Text(
                              'Efectivo hasta ahora: \$${totalEfectivo.toStringAsFixed(2)}',
                            ),
                            Text(
                              'Transferencia hasta ahora: \$${totalTransferencia.toStringAsFixed(2)}',
                            ),
                            Text(
                              'Credito hasta ahora: \$${totalCredito.toStringAsFixed(2)}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Cobranza',
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            Text(
                              'Cobranza: \$${totalCobranza.toStringAsFixed(2)}',
                            ),
                            Text(
                              'Cobranza efectivo: \$${totalCobranzaEfectivo.toStringAsFixed(2)}',
                            ),
                            Text(
                              'Cobranza transferencia: \$${totalCobranzaTransferencia.toStringAsFixed(2)}',
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Recibido hasta ahora: \$${totalCobrado.toStringAsFixed(2)}',
                            ),
                            const SizedBox(height: 12),
                            FilledButton(
                              onPressed: _procesando
                                  ? null
                                  : () => _confirmarCerrarRuta(rutaActiva),
                              child: Text(
                                _procesando ? 'Cerrando...' : 'Cerrar ruta',
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 24),
                  Text(
                    'Cortes cerrados',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  if (rutasCerradas.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: Text('No hay cortes cerrados'),
                      ),
                    )
                  else
                    ...rutasCerradas.map(
                      (ruta) => Card(
                        child: Column(
                          children: [
                            ListTile(
                              title: Text('Ruta #${ruta.id ?? '-'}'),
                              subtitle: Text(
                                'Inicio: ${_formatearFecha(ruta.fechaInicio)}\n'
                                'Fin: ${_formatearFecha(ruta.fechaFin ?? '-')}\n'
                                'Efectivo: \$${ruta.totalEfectivo.toStringAsFixed(2)} | '
                                'Transf: \$${ruta.totalTransferencia.toStringAsFixed(2)}\n'
                                'Credito: \$${ruta.totalCredito.toStringAsFixed(2)} | '
                                'Cobranza: \$${ruta.totalCobranza.toStringAsFixed(2)}\n'
                                'Recibido: \$${ruta.totalCobrado.toStringAsFixed(2)}',
                              ),
                              trailing: Text(
                                '\$${ruta.totalMonto.toStringAsFixed(2)}',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              isThreeLine: true,
                            ),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed: () => _verReporteInventario(ruta),
                                child: const Text('Ver inventario'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }
}

class _InventarioInicialRutaDialog extends StatefulWidget {
  const _InventarioInicialRutaDialog({required this.productos});

  final List<ProductoModel> productos;

  @override
  State<_InventarioInicialRutaDialog> createState() =>
      _InventarioInicialRutaDialogState();
}

class _InventarioInicialRutaDialogState
    extends State<_InventarioInicialRutaDialog> {
  final _formKey = GlobalKey<FormState>();
  late final Map<int, TextEditingController> _controllers;

  @override
  void initState() {
    super.initState();
    _controllers = {
      for (final producto in widget.productos)
        if (producto.id != null)
          producto.id!: TextEditingController(text: '0'),
    };
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  void _confirmar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.of(context).pop({
      for (final entry in _controllers.entries)
        entry.key: int.parse(entry.value.text),
    });
  }

  String? _validarStock(String? value) {
    final stock = int.tryParse(value ?? '');

    if (stock == null || stock < 0) {
      return 'Ingresa 0 o mas';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Inventario inicial'),
      content: SizedBox(
        width: double.maxFinite,
        child: Form(
          key: _formKey,
          child: ListView.separated(
            shrinkWrap: true,
            itemCount: widget.productos.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final producto = widget.productos[index];
              final productoId = producto.id;

              if (productoId == null) {
                return const SizedBox.shrink();
              }

              return TextFormField(
                controller: _controllers[productoId],
                decoration: InputDecoration(
                  labelText: producto.nombre,
                  helperText: 'Codigo: ${producto.codigo ?? '-'}',
                  border: const OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                validator: _validarStock,
              );
            },
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          onPressed: _confirmar,
          child: const Text('Iniciar ruta'),
        ),
      ],
    );
  }
}
