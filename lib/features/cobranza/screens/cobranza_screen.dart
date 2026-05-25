import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/models/abono_credito_model.dart';
import 'package:kalex_ruta/data/models/venta_model.dart';
import 'package:kalex_ruta/data/repositories/cobranza_repository.dart';
import 'package:kalex_ruta/data/repositories/ruta_repository.dart';

class CobranzaScreen extends StatefulWidget {
  const CobranzaScreen({super.key});

  @override
  State<CobranzaScreen> createState() => _CobranzaScreenState();
}

class _CobranzaScreenState extends State<CobranzaScreen> {
  final _cobranzaRepository = CobranzaRepository();
  final _rutaRepository = RutaRepository();

  List<Map<String, dynamic>> _clientes = [];
  List<VentaModel> _ventasPendientes = [];
  List<AbonoCreditoModel> _abonosCliente = [];
  int? _clienteSeleccionadoId;
  String? _clienteSeleccionadoNombre;
  bool _cargandoClientes = true;
  bool _cargandoDetalle = false;

  @override
  void initState() {
    super.initState();
    _cargarClientes();
  }

  Future<void> _cargarClientes() async {
    setState(() {
      _cargandoClientes = true;
    });

    final clientes = await _cobranzaRepository.obtenerClientesConSaldoPendiente();

    if (!mounted) {
      return;
    }

    setState(() {
      _clientes = clientes;
      _cargandoClientes = false;
    });
  }

  Future<void> _seleccionarCliente(
    int clienteId,
    String clienteNombre,
  ) async {
    setState(() {
      _clienteSeleccionadoId = clienteId;
      _clienteSeleccionadoNombre = clienteNombre;
      _cargandoDetalle = true;
    });

    final ventas = await _cobranzaRepository.obtenerVentasPendientesPorCliente(
      clienteId,
    );
    final abonos = await _cobranzaRepository.obtenerAbonosPorCliente(clienteId);

    if (!mounted) {
      return;
    }

    setState(() {
      _ventasPendientes = ventas;
      _abonosCliente = abonos;
      _cargandoDetalle = false;
    });
  }

  Future<void> _registrarAbono(VentaModel venta) async {
    final clienteId = _clienteSeleccionadoId;

    if (clienteId == null || venta.id == null) {
      return;
    }

    final saldoVenta = _saldoPendienteVenta(venta);
    final resultado = await showModalBottomSheet<_AbonoFormResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _AbonoFormSheet(saldoVenta: saldoVenta);
      },
    );

    if (resultado == null) {
      return;
    }

    try {
      final rutaActiva = await _rutaRepository.obtenerRutaActiva();

      await _cobranzaRepository.registrarAbono(
        clienteId: clienteId,
        ventaId: venta.id!,
        monto: resultado.monto,
        metodoPago: resultado.metodoPago,
        rutaId: rutaActiva?.id,
      );

      if (!mounted) {
        return;
      }

      _mostrarMensaje('Abono registrado correctamente');
      await _cargarClientes();

      if (_clienteSeleccionadoNombre != null) {
        await _seleccionarCliente(clienteId, _clienteSeleccionadoNombre!);
      }
    } catch (error) {
      _mostrarMensaje('No se pudo registrar el abono: $error');
    }
  }

  double _saldoPendienteVenta(VentaModel venta) {
    final abonado = _abonosCliente
        .where((abono) => abono.ventaId == venta.id)
        .fold<double>(0, (total, abono) => total + abono.monto);

    return venta.total - abonado;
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cobranza'),
        actions: [
          IconButton(
            onPressed: _cargarClientes,
            icon: const Icon(Icons.refresh),
            tooltip: 'Recargar',
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Clientes con saldo pendiente',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_cargandoClientes)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_clientes.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No hay clientes con saldo pendiente'),
                ),
              )
            else
              ..._clientes.map(
                (cliente) {
                  final clienteId = cliente['cliente_id'] as int;
                  final nombre = cliente['cliente_nombre'] as String;
                  final saldo =
                      (cliente['saldo_pendiente'] as num? ?? 0).toDouble();

                  return Card(
                    child: ListTile(
                      title: Text(nombre),
                      subtitle: Text('Saldo: \$${saldo.toStringAsFixed(2)}'),
                      selected: _clienteSeleccionadoId == clienteId,
                      onTap: () => _seleccionarCliente(clienteId, nombre),
                    ),
                  );
                },
              ),
            const SizedBox(height: 24),
            Text(
              _clienteSeleccionadoNombre == null
                  ? 'Ventas pendientes'
                  : 'Ventas pendientes de $_clienteSeleccionadoNombre',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_clienteSeleccionadoId == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text('Selecciona un cliente'),
                ),
              )
            else if (_cargandoDetalle)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_ventasPendientes.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(
                  child: Text('Este cliente no tiene ventas pendientes'),
                ),
              )
            else
              ..._ventasPendientes.map(
                (venta) {
                  final saldo = _saldoPendienteVenta(venta);

                  return Card(
                    child: ListTile(
                      title: Text('Venta #${venta.id ?? '-'}'),
                      subtitle: Text(
                        'Fecha: ${_formatearFecha(venta.fecha)}\n'
                        'Total: \$${venta.total.toStringAsFixed(2)} | '
                        'Saldo: \$${saldo.toStringAsFixed(2)}',
                      ),
                      trailing: FilledButton(
                        onPressed: saldo <= 0 ? null : () => _registrarAbono(venta),
                        child: const Text('Abonar'),
                      ),
                      isThreeLine: true,
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _AbonoFormSheet extends StatefulWidget {
  const _AbonoFormSheet({
    required this.saldoVenta,
  });

  final double saldoVenta;

  @override
  State<_AbonoFormSheet> createState() => _AbonoFormSheetState();
}

class _AbonoFormSheetState extends State<_AbonoFormSheet> {
  final _formKey = GlobalKey<FormState>();
  final _montoController = TextEditingController();
  String _metodoPago = 'efectivo';

  @override
  void dispose() {
    _montoController.dispose();
    super.dispose();
  }

  void _guardar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.of(context).pop(
      _AbonoFormResult(
        monto: double.parse(_montoController.text),
        metodoPago: _metodoPago,
      ),
    );
  }

  String? _validarMonto(String? value) {
    final monto = double.tryParse(value ?? '');

    if (monto == null || monto <= 0) {
      return 'Ingresa un monto mayor a 0';
    }

    if (monto > widget.saldoVenta) {
      return 'El abono no puede superar el saldo pendiente';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Registrar abono',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text('Saldo pendiente: \$${widget.saldoVenta.toStringAsFixed(2)}'),
              const SizedBox(height: 16),
              TextFormField(
                controller: _montoController,
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                validator: _validarMonto,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _metodoPago,
                decoration: const InputDecoration(
                  labelText: 'Metodo de pago',
                  border: OutlineInputBorder(),
                ),
                items: const [
                  DropdownMenuItem(
                    value: 'efectivo',
                    child: Text('efectivo'),
                  ),
                  DropdownMenuItem(
                    value: 'transferencia',
                    child: Text('transferencia'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) {
                    return;
                  }

                  setState(() {
                    _metodoPago = value;
                  });
                },
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _guardar,
                child: const Text('Guardar abono'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AbonoFormResult {
  const _AbonoFormResult({
    required this.monto,
    required this.metodoPago,
  });

  final double monto;
  final String metodoPago;
}
