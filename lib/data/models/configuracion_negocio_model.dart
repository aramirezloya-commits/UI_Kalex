class ConfiguracionNegocioModel {
  const ConfiguracionNegocioModel({
    this.id = 1,
    this.nombreNegocio = 'KALEX RUTA',
    this.rfc,
    this.telefono,
    this.direccion,
    this.mensajeTicket = 'Gracias por su compra',
    this.nombreRuta,
    this.moneda = r'$',
    this.adminPin = '1234',
  });

  final int id;
  final String nombreNegocio;
  final String? rfc;
  final String? telefono;
  final String? direccion;
  final String mensajeTicket;
  final String? nombreRuta;
  final String moneda;
  final String adminPin;

  factory ConfiguracionNegocioModel.fromMap(Map<String, dynamic> map) {
    return ConfiguracionNegocioModel(
      id: map['id'] as int? ?? 1,
      nombreNegocio: map['nombre_negocio'] as String? ?? 'KALEX RUTA',
      rfc: map['rfc'] as String?,
      telefono: map['telefono'] as String?,
      direccion: map['direccion'] as String?,
      mensajeTicket:
          map['mensaje_ticket'] as String? ?? 'Gracias por su compra',
      nombreRuta: map['nombre_ruta'] as String?,
      moneda: map['moneda'] as String? ?? r'$',
      adminPin: map['admin_pin'] as String? ?? '1234',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nombre_negocio': nombreNegocio,
      'rfc': rfc,
      'telefono': telefono,
      'direccion': direccion,
      'mensaje_ticket': mensajeTicket,
      'nombre_ruta': nombreRuta,
      'moneda': moneda,
      'admin_pin': adminPin,
    };
  }
}
