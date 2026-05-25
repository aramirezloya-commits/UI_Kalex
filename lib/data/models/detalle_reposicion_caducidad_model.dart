class DetalleReposicionCaducidadModel {
  const DetalleReposicionCaducidadModel({
    this.id,
    required this.reposicionId,
    required this.articuloCaducadoId,
    required this.nombreArticuloCaducado,
    required this.cantidadCaducada,
    required this.motivo,
    required this.articuloEntregadoId,
    required this.nombreArticuloEntregado,
    required this.cantidadEntregada,
  });

  final int? id;
  final int reposicionId;
  final String articuloCaducadoId;
  final String nombreArticuloCaducado;
  final int cantidadCaducada;
  final String motivo;
  final String articuloEntregadoId;
  final String nombreArticuloEntregado;
  final int cantidadEntregada;

  factory DetalleReposicionCaducidadModel.fromMap(Map<String, dynamic> map) {
    return DetalleReposicionCaducidadModel(
      id: map['id'] as int?,
      reposicionId: map['reposicion_id'] as int,
      articuloCaducadoId: map['articulo_caducado_id'].toString(),
      nombreArticuloCaducado: map['nombre_articulo_caducado'] as String,
      cantidadCaducada: map['cantidad_caducada'] as int,
      motivo: map['motivo'] as String? ?? '',
      articuloEntregadoId: map['articulo_entregado_id'].toString(),
      nombreArticuloEntregado: map['nombre_articulo_entregado'] as String,
      cantidadEntregada: map['cantidad_entregada'] as int,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'reposicion_id': reposicionId,
      'articulo_caducado_id': articuloCaducadoId,
      'nombre_articulo_caducado': nombreArticuloCaducado,
      'cantidad_caducada': cantidadCaducada,
      'motivo': motivo,
      'articulo_entregado_id': articuloEntregadoId,
      'nombre_articulo_entregado': nombreArticuloEntregado,
      'cantidad_entregada': cantidadEntregada,
    };
  }
}
