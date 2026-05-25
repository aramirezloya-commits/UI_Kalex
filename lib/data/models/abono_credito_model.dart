class AbonoCreditoModel {
  const AbonoCreditoModel({
    this.id,
    required this.clienteId,
    this.ventaId,
    this.rutaId,
    required this.fecha,
    required this.monto,
    required this.metodoPago,
  });

  final int? id;
  final int clienteId;
  final int? ventaId;
  final int? rutaId;
  final String fecha;
  final double monto;
  final String metodoPago;

  factory AbonoCreditoModel.fromMap(Map<String, dynamic> map) {
    return AbonoCreditoModel(
      id: map['id'] as int?,
      clienteId: map['cliente_id'] as int,
      ventaId: map['venta_id'] as int?,
      rutaId: map['ruta_id'] as int?,
      fecha: map['fecha'] as String,
      monto: (map['monto'] as num).toDouble(),
      metodoPago: map['metodo_pago'] as String,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'cliente_id': clienteId,
      'venta_id': ventaId,
      'ruta_id': rutaId,
      'fecha': fecha,
      'monto': monto,
      'metodo_pago': metodoPago,
    };
  }
}
