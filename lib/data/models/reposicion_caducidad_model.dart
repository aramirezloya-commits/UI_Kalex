class ReposicionCaducidadModel {
  const ReposicionCaducidadModel({
    this.id,
    required this.fecha,
    this.rutaId,
    this.clienteId,
    this.clienteNombre,
  });

  final int? id;
  final String fecha;
  final int? rutaId;
  final int? clienteId;
  final String? clienteNombre;

  factory ReposicionCaducidadModel.fromMap(Map<String, dynamic> map) {
    return ReposicionCaducidadModel(
      id: map['id'] as int?,
      fecha: map['fecha'] as String,
      rutaId: map['ruta_id'] as int?,
      clienteId: map['cliente_id'] as int?,
      clienteNombre: map['cliente_nombre'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fecha': fecha,
      'ruta_id': rutaId,
      'cliente_id': clienteId,
      'cliente_nombre': clienteNombre,
    };
  }
}
