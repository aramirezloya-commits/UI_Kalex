import 'package:flutter/material.dart';
import 'package:kalex_ruta/data/models/configuracion_negocio_model.dart';
import 'package:kalex_ruta/data/models/detalle_venta_model.dart';
import 'package:kalex_ruta/data/models/venta_model.dart';

class TicketPreview extends StatelessWidget {
  const TicketPreview({
    super.key,
    required this.venta,
    required this.detalles,
    required this.configuracion,
  });

  final VentaModel venta;
  final List<DetalleVentaModel> detalles;
  final ConfiguracionNegocioModel configuracion;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              configuracion.nombreNegocio,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if (configuracion.rfc != null)
              Text(
                'RFC: ${configuracion.rfc}',
                textAlign: TextAlign.center,
              ),
            if (configuracion.telefono != null)
              Text(
                'Tel: ${configuracion.telefono}',
                textAlign: TextAlign.center,
              ),
            if (configuracion.direccion != null)
              Text(
                configuracion.direccion!,
                textAlign: TextAlign.center,
              ),
            const SizedBox(height: 12),
            _TicketRow(label: 'Venta', value: '#${venta.id ?? '-'}'),
            _TicketRow(
              label: 'Cliente',
              value: venta.clienteNombre ?? 'Publico general',
            ),
            _TicketRow(label: 'Fecha', value: _formatearFecha(venta.fecha)),
            _TicketRow(label: 'Metodo de pago', value: venta.metodoPago),
            _TicketRow(label: 'Estado', value: venta.estado),
            const Divider(height: 24),
            ...detalles.map(
              (detalle) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      detalle.nombreProducto,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${detalle.cantidad} x \$${detalle.precioUnitario.toStringAsFixed(2)}',
                        ),
                        Text('\$${detalle.subtotal.toStringAsFixed(2)}'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '\$${venta.total.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            if (venta.metodoPago == 'credito') ...[
              const Divider(height: 24),
              Text(
                'Credito',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              _TicketRow(
                label: 'Credito anterior',
                value: '\$${venta.creditoAnterior.toStringAsFixed(2)}',
              ),
              _TicketRow(
                label: 'Venta a credito',
                value: '\$${venta.total.toStringAsFixed(2)}',
              ),
              _TicketRow(
                label: 'Saldo pendiente',
                value: '\$${venta.creditoResultante.toStringAsFixed(2)}',
              ),
              _TicketRow(
                label: 'Limite de credito',
                value: '\$${venta.limiteCreditoCliente.toStringAsFixed(2)}',
              ),
              _TicketRow(
                label: 'Credito disponible',
                value:
                    '\$${(venta.limiteCreditoCliente - venta.creditoResultante).toStringAsFixed(2)}',
              ),
            ],
            const SizedBox(height: 12),
            Text(
              configuracion.mensajeTicket,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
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
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
