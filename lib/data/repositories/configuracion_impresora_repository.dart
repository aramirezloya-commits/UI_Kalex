import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:kalex_ruta/data/models/configuracion_impresora_model.dart';
import 'package:sqflite/sqflite.dart';

class ConfiguracionImpresoraRepository {
  static const String _tableName = 'configuracion_impresora';

  Future<void> guardarImpresora({
    required String nombre,
    required String direccion,
  }) async {
    final db = await AppDatabase.instance.database;

    await db.insert(
      _tableName,
      ConfiguracionImpresoraModel(
        nombreImpresora: nombre,
        direccionImpresora: direccion,
      ).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<ConfiguracionImpresoraModel?> obtenerImpresoraGuardada() async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return ConfiguracionImpresoraModel.fromMap(maps.first);
  }

  Future<void> eliminarImpresoraGuardada() async {
    final db = await AppDatabase.instance.database;

    await db.delete(
      _tableName,
      where: 'id = ?',
      whereArgs: [1],
    );
  }
}
