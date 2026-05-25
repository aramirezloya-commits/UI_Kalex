import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:kalex_ruta/data/models/configuracion_negocio_model.dart';
import 'package:kalex_ruta/data/repositories/pin_repository.dart';
import 'package:sqflite/sqflite.dart';

class ConfiguracionRepository {
  static const String _tableName = 'configuracion_negocio';

  Future<ConfiguracionNegocioModel> obtenerConfiguracion() async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return ConfiguracionNegocioModel.fromMap(maps.first);
    }

    const configuracion = ConfiguracionNegocioModel();
    await guardarConfiguracion(configuracion);

    return configuracion;
  }

  Future<int> guardarConfiguracion(
    ConfiguracionNegocioModel configuracion,
  ) async {
    final db = await AppDatabase.instance.database;

    return db.insert(
      _tableName,
      configuracion.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<bool> validarAdminPin(String pin) async {
    return PinRepository().validarPinAdmin(pin);
  }

  Future<void> actualizarAdminPin(String pin) async {
    await PinRepository().actualizarPinAdmin(pin);
    final configuracion = await obtenerConfiguracion();

    await guardarConfiguracion(
      ConfiguracionNegocioModel(
        nombreNegocio: configuracion.nombreNegocio,
        rfc: configuracion.rfc,
        telefono: configuracion.telefono,
        direccion: configuracion.direccion,
        mensajeTicket: configuracion.mensajeTicket,
        nombreRuta: configuracion.nombreRuta,
        moneda: configuracion.moneda,
        adminPin: pin.trim(),
      ),
    );
  }
}
