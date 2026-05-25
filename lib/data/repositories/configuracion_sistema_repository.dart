import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:sqflite/sqflite.dart';

class ConfiguracionSistemaRepository {
  static const String _tableName = 'configuraciones';

  static const String claveModoInventario = 'modo_inventario';
  static const String claveUsarPassword = 'usar_password';
  static const String claveCorteSoloPatron = 'corte_solo_patron';
  static const String clavePinOperativo = 'pin_operativo';
  static const String clavePinAdmin = 'pin_admin';

  static const String modoSinInventario = 'sin_inventario';
  static const String modoControlado = 'controlado';

  static const Map<String, String> _defaults = {
    claveModoInventario: modoControlado,
    claveUsarPassword: '1',
    claveCorteSoloPatron: '1',
    clavePinOperativo: '1234',
    clavePinAdmin: '0000',
  };

  Future<String> obtenerConfiguracion(String clave) async {
    await asegurarConfiguracionesPorDefecto();
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      _tableName,
      columns: ['valor'],
      where: 'clave = ?',
      whereArgs: [clave],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return _normalizarValor(clave, maps.first['valor'] as String);
    }

    final valorDefault = _defaults[clave];

    if (valorDefault == null) {
      throw ArgumentError('Configuracion no encontrada: $clave');
    }

    await actualizarConfiguracion(clave, valorDefault);

    return valorDefault;
  }

  Future<void> actualizarConfiguracion(String clave, String valor) async {
    _validarConfiguracion(clave, valor);
    final db = await AppDatabase.instance.database;

    await db.insert(_tableName, {
      'clave': clave,
      'valor': valor,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<String> obtenerModoInventario() async {
    return obtenerConfiguracion(claveModoInventario);
  }

  Future<bool> usaPassword() async {
    return (await obtenerConfiguracion(claveUsarPassword)) == '1';
  }

  Future<bool> corteSoloPatron() async {
    return (await obtenerConfiguracion(claveCorteSoloPatron)) == '1';
  }

  Future<void> asegurarConfiguracionesPorDefecto() async {
    final db = await AppDatabase.instance.database;

    // Las configuraciones son clave/valor; los defaults completan instalaciones
    // nuevas o bases actualizadas sin sobrescribir preferencias ya guardadas.
    for (final entry in _defaults.entries) {
      await db.insert(_tableName, {
        'clave': entry.key,
        'valor': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  void _validarConfiguracion(String clave, String valor) {
    if (!_defaults.containsKey(clave)) {
      throw ArgumentError('Configuracion no soportada: $clave');
    }

    if (clave == claveModoInventario &&
        valor != modoSinInventario &&
        valor != modoControlado) {
      throw ArgumentError('Modo de inventario no valido: $valor');
    }

    if ((clave == claveUsarPassword || clave == claveCorteSoloPatron) &&
        valor != '0' &&
        valor != '1') {
      throw ArgumentError('La configuracion $clave solo acepta 0 o 1.');
    }

    if ((clave == clavePinOperativo || clave == clavePinAdmin) &&
        valor.trim().length < 4) {
      throw ArgumentError('El PIN debe tener al menos 4 caracteres.');
    }
  }

  String _normalizarValor(String clave, String valor) {
    if (clave == claveModoInventario && valor == 'ilimitado') {
      return modoSinInventario;
    }

    return valor;
  }
}
