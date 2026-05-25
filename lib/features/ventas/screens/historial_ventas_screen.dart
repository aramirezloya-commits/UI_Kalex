import 'package:flutter/material.dart';
import 'package:kalex_ruta/data/models/detalle_venta_model.dart';
import 'package:kalex_ruta/data/models/venta_model.dart';
import 'package:kalex_ruta/data/repositories/venta_repository.dart';
import 'package:kalex_ruta/routes/app_routes.dart';

class HistorialVentasScreen extends StatefulWidget {
  const HistorialVentasScreen({super.key});

  @override
  State<HistorialVentasScreen> createState() => _HistorialVentasScreenState();
}

class _HistorialVentasScreenState extends State<HistorialVentasScreen> {
  final _repository = VentaRepository();
  final _busquedaController = TextEditingController();

  List<VentaModel> _ventas = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _buscarVentas();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Future<void> _buscarVentas() async {
    setState(() {
      _cargando = true;
    });

    final ventas = await _repository.buscarVentas(_busquedaController.text);

    if (!mounted) {
      return;
    }

    setState(() {
      _ventas = ventas;
      _cargando = false;
    });
  }

  Future<void> _limpiarBusqueda() async {
    _busquedaController.clear();
    await _buscarVentas();
  }

  Future<void> _mostrarDetalle(VentaModel venta) async {
    final ventaId = venta.id;

    if (ventaId == null) {
      return;
    }

    final detalles = await _repository.obtenerDetallePorVenta(ventaId);

    if (!mounted) {
      return;
    }

    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Venta #$ventaId'),
          content: SizedBox(
            width: double.maxFinite,
            child: _DetalleVentaList(detalles: detalles),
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

  void _abrirTicket(VentaModel venta) {
    final ventaId = venta.id;

    if (ventaId == null) {
      return;
    }

    Navigator.of(context).pushNamed(
      AppRoutes.ticket,
      arguments: ventaId,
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
        title: const Text('Historial de ventas'),
        actions: [
          IconButton(
            onPressed: _buscarVentas,
            icon: const Icon(Icons.refresh),
            tooltip: 'Recargar ventas',
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _buscarVentas,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _busquedaController,
                decoration: InputDecoration(
                  labelText: 'Buscar por venta, ruta, cliente, producto o total',
                  border: const OutlineInputBorder(),
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _busquedaController.text.isEmpty
                      ? null
                      : IconButton(
                          onPressed: _limpiarBusqueda,
                          icon: const Icon(Icons.clear),
                          tooltip: 'Limpiar busqueda',
                        ),
                ),
                onChanged: (_) => _buscarVentas(),
              ),
              const SizedBox(height: 16),
              if (_cargando)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_ventas.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text('No hay ventas registradas'),
                  ),
                )
              else
                ..._ventas.map(
                  (venta) => Card(
                    child: Column(
                      children: [
                        ListTile(
                          title: Text('Venta #${venta.id ?? '-'}'),
                          subtitle: Text(
                            'Ruta: ${venta.rutaId ?? '-'}\n'
                            'Cliente: ${venta.clienteNombre ?? 'Publico general'}\n'
                            'Fecha: ${_formatearFecha(venta.fecha)}\n'
                            'Metodo: ${venta.metodoPago} | '
                            'Estado: ${venta.estado}',
                          ),
                          trailing: Text(
                            '\$${venta.total.toStringAsFixed(2)}',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          isThreeLine: false,
                          onTap: () => _mostrarDetalle(venta),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: venta.id == null
                                ? null
                                : () => _abrirTicket(venta),
                            icon: const Icon(Icons.receipt_long),
                            label: const Text('Ver ticket'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetalleVentaList extends StatelessWidget {
  const _DetalleVentaList({
    required this.detalles,
  });

  final List<DetalleVentaModel> detalles;

  @override
  Widget build(BuildContext context) {
    if (detalles.isEmpty) {
      return const Text('Esta venta no tiene detalle registrado');
    }

    return ListView.separated(
      shrinkWrap: true,
      itemCount: detalles.length,
      separatorBuilder: (context, index) => const Divider(),
      itemBuilder: (context, index) {
        final detalle = detalles[index];

        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(detalle.nombreProducto),
          subtitle: Text(
            'Cantidad: ${detalle.cantidad} | '
            'P. unitario: \$${detalle.precioUnitario.toStringAsFixed(2)}',
          ),
          trailing: Text('\$${detalle.subtotal.toStringAsFixed(2)}'),
        );
      },
    );
  }
}
