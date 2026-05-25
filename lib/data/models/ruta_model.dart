class RutaModel {
  const RutaModel({
    this.id,
    required this.fechaInicio,
    this.fechaFin,
    this.estado = 'abierta',
    this.totalVentas = 0,
    this.totalMonto = 0,
    this.totalEfectivo = 0,
    this.totalTransferencia = 0,
    this.totalCredito = 0,
    this.totalCobrado = 0,
    this.totalCobranza = 0,
    this.totalCobranzaEfectivo = 0,
    this.totalCobranzaTransferencia = 0,
  });

  final int? id;
  final String fechaInicio;
  final String? fechaFin;
  final String estado;
  final int totalVentas;
  final double totalMonto;
  final double totalEfectivo;
  final double totalTransferencia;
  final double totalCredito;
  final double totalCobrado;
  final double totalCobranza;
  final double totalCobranzaEfectivo;
  final double totalCobranzaTransferencia;

  factory RutaModel.fromMap(Map<String, dynamic> map) {
    return RutaModel(
      id: map['id'] as int?,
      fechaInicio: map['fecha_inicio'] as String,
      fechaFin: map['fecha_fin'] as String?,
      estado: map['estado'] as String? ?? 'abierta',
      totalVentas: map['total_ventas'] as int? ?? 0,
      totalMonto: (map['total_monto'] as num? ?? 0).toDouble(),
      totalEfectivo: (map['total_efectivo'] as num? ?? 0).toDouble(),
      totalTransferencia:
          (map['total_transferencia'] as num? ?? 0).toDouble(),
      totalCredito: (map['total_credito'] as num? ?? 0).toDouble(),
      totalCobrado: (map['total_cobrado'] as num? ?? 0).toDouble(),
      totalCobranza: (map['total_cobranza'] as num? ?? 0).toDouble(),
      totalCobranzaEfectivo:
          (map['total_cobranza_efectivo'] as num? ?? 0).toDouble(),
      totalCobranzaTransferencia:
          (map['total_cobranza_transferencia'] as num? ?? 0).toDouble(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fecha_inicio': fechaInicio,
      'fecha_fin': fechaFin,
      'estado': estado,
      'total_ventas': totalVentas,
      'total_monto': totalMonto,
      'total_efectivo': totalEfectivo,
      'total_transferencia': totalTransferencia,
      'total_credito': totalCredito,
      'total_cobrado': totalCobrado,
      'total_cobranza': totalCobranza,
      'total_cobranza_efectivo': totalCobranzaEfectivo,
      'total_cobranza_transferencia': totalCobranzaTransferencia,
    };
  }
}
