class VentaModel {
  const VentaModel({
    this.id,
    required this.fecha,
    required this.total,
    this.metodoPago = 'efectivo',
    this.estado = 'pagada',
    this.rutaId,
    this.clienteId,
    this.clienteNombre,
    this.creditoAnterior = 0,
    this.creditoResultante = 0,
    this.limiteCreditoCliente = 0,
  });

  final int? id;
  final String fecha;
  final double total;
  final String metodoPago;
  final String estado;
  final int? rutaId;
  final int? clienteId;
  final String? clienteNombre;
  final double creditoAnterior;
  final double creditoResultante;
  final double limiteCreditoCliente;

  factory VentaModel.fromMap(Map<String, dynamic> map) {
    return VentaModel(
      id: map['id'] as int?,
      fecha: map['fecha'] as String,
      total: (map['total'] as num).toDouble(),
      metodoPago: map['metodo_pago'] as String? ?? 'efectivo',
      estado: map['estado'] as String? ?? 'pagada',
      rutaId: map['ruta_id'] as int?,
      clienteId: map['cliente_id'] as int?,
      clienteNombre: map['cliente_nombre'] as String?,
      creditoAnterior: (map['credito_anterior'] as num? ?? 0).toDouble(),
      creditoResultante: (map['credito_resultante'] as num? ?? 0).toDouble(),
      limiteCreditoCliente:
          (map['limite_credito_cliente'] as num? ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fecha': fecha,
      'total': total,
      'metodo_pago': metodoPago,
      'estado': estado,
      'ruta_id': rutaId,
      'cliente_id': clienteId,
      'cliente_nombre': clienteNombre,
      'credito_anterior': creditoAnterior,
      'credito_resultante': creditoResultante,
      'limite_credito_cliente': limiteCreditoCliente,
    };
  }
}
