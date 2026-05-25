class ProductoModel {
  const ProductoModel({
    this.id,
    this.codigo,
    required this.nombre,
    required this.precio,
    required this.stock,
    this.activo = 1,
  });

  final int? id;
  final String? codigo;
  final String nombre;
  final double precio;
  final int stock;
  final int activo;

  factory ProductoModel.fromMap(Map<String, dynamic> map) {
    return ProductoModel(
      id: map['id'] as int?,
      codigo: map['codigo'] as String?,
      nombre: map['nombre'] as String,
      precio: (map['precio'] as num).toDouble(),
      stock: map['stock'] as int,
      activo: map['activo'] as int? ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'codigo': codigo,
      'nombre': nombre,
      'precio': precio,
      'stock': stock,
      'activo': activo,
    };
  }
}
