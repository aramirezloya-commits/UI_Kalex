class ClienteModel {
  const ClienteModel({
    this.id,
    required this.nombre,
    this.rfc,
    this.ubicacion,
    this.tieneCredito = 0,
    this.limiteCredito = 0,
    this.activo = 1,
  });

  final int? id;
  final String nombre;
  final String? rfc;
  final String? ubicacion;
  final int tieneCredito;
  final double limiteCredito;
  final int activo;

  factory ClienteModel.fromMap(Map<String, dynamic> map) {
    return ClienteModel(
      id: map['id'] as int?,
      nombre: map['nombre'] as String,
      rfc: map['rfc'] as String?,
      ubicacion: map['ubicacion'] as String?,
      tieneCredito: map['tiene_credito'] as int? ?? 0,
      limiteCredito: (map['limite_credito'] as num? ?? 0).toDouble(),
      activo: map['activo'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre': nombre,
      'rfc': rfc,
      'ubicacion': ubicacion,
      'tiene_credito': tieneCredito,
      'limite_credito': limiteCredito,
      'activo': activo,
    };
  }
}
