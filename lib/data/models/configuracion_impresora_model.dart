class ConfiguracionImpresoraModel {
  const ConfiguracionImpresoraModel({
    this.nombreImpresora,
    this.direccionImpresora,
  });

  final String? nombreImpresora;
  final String? direccionImpresora;

  factory ConfiguracionImpresoraModel.fromMap(Map<String, dynamic> map) {
    return ConfiguracionImpresoraModel(
      nombreImpresora: map['nombre_impresora'] as String?,
      direccionImpresora: map['direccion_impresora'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': 1,
      'nombre_impresora': nombreImpresora,
      'direccion_impresora': direccionImpresora,
    };
  }
}
