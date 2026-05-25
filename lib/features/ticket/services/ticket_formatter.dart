import 'package:kalex_ruta/data/models/configuracion_negocio_model.dart';
import 'package:kalex_ruta/data/models/detalle_venta_model.dart';
import 'package:kalex_ruta/data/models/venta_model.dart';

class TicketFormatter {
  String generarTextoTicket({
    required VentaModel venta,
    required List<DetalleVentaModel> detalles,
    ConfiguracionNegocioModel configuracion = const ConfiguracionNegocioModel(),
  }) {
    final buffer = StringBuffer()
      ..writeln(configuracion.nombreNegocio);

    if (configuracion.rfc != null) {
      buffer.writeln('RFC: ${configuracion.rfc}');
    }

    if (configuracion.telefono != null) {
      buffer.writeln('Tel: ${configuracion.telefono}');
    }

    if (configuracion.direccion != null) {
      buffer.writeln(configuracion.direccion);
    }

    buffer
      ..writeln('Venta #${venta.id ?? '-'}')
      ..writeln('Fecha: ${_formatearFecha(venta.fecha)}')
      ..writeln('Cliente: ${venta.clienteNombre ?? 'Publico general'}')
      ..writeln('Metodo: ${venta.metodoPago}')
      ..writeln('Estado: ${venta.estado}')
      ..writeln('------------------------------');

    for (final detalle in detalles) {
      buffer
        ..writeln(detalle.nombreProducto)
        ..writeln(
          '${detalle.cantidad} x \$${detalle.precioUnitario.toStringAsFixed(2)}'
          ' = \$${detalle.subtotal.toStringAsFixed(2)}',
        );
    }

    buffer
      ..writeln('------------------------------')
      ..writeln('TOTAL: \$${venta.total.toStringAsFixed(2)}');

    if (venta.metodoPago == 'credito') {
      buffer
        ..writeln('------------------------------')
        ..writeln('CREDITO')
        ..writeln('Cred. anterior: \$${venta.creditoAnterior.toStringAsFixed(2)}')
        ..writeln('Venta credito: \$${venta.total.toStringAsFixed(2)}')
        ..writeln('Saldo actual: \$${venta.creditoResultante.toStringAsFixed(2)}')
        ..writeln('Limite: \$${venta.limiteCreditoCliente.toStringAsFixed(2)}')
        ..writeln(
          'Disponible: \$${(venta.limiteCreditoCliente - venta.creditoResultante).toStringAsFixed(2)}',
        );
    }

    buffer
      ..writeln('------------------------------')
      ..writeln(configuracion.mensajeTicket);

    return buffer.toString();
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
