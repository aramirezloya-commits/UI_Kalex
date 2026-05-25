import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:kalex_ruta/data/models/cliente_model.dart';

class ClienteRepository {
  static const String _tableName = 'clientes';

  Future<int> insertarCliente(ClienteModel cliente) async {
    final db = await AppDatabase.instance.database;
    final map = cliente.toMap()..remove('id');

    return db.insert(_tableName, map);
  }

  Future<List<ClienteModel>> obtenerClientesActivos() async {
    return buscarClientes('', estado: 'activos');
  }

  Future<List<ClienteModel>> buscarClientes(
    String termino, {
    String estado = 'activos',
  }) async {
    final terminoLimpio = termino.trim();
    final db = await AppDatabase.instance.database;
    final whereParts = <String>[];
    final whereArgs = <Object>[];

    if (estado == 'activos') {
      whereParts.add('activo = ?');
      whereArgs.add(1);
    } else if (estado == 'inactivos') {
      whereParts.add('activo = ?');
      whereArgs.add(0);
    }

    if (terminoLimpio.isNotEmpty) {
      final likeTermino = '%$terminoLimpio%';
      whereParts.add('(nombre LIKE ? OR rfc LIKE ? OR ubicacion LIKE ?)');
      whereArgs.addAll([likeTermino, likeTermino, likeTermino]);
    }

    final maps = await db.query(
      _tableName,
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'nombre ASC',
    );

    return maps.map(ClienteModel.fromMap).toList();
  }

  Future<ClienteModel?> obtenerClientePorId(int id) async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _tableName,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return ClienteModel.fromMap(maps.first);
  }

  Future<int> actualizarCliente(ClienteModel cliente) async {
    if (cliente.id == null) {
      throw ArgumentError('El cliente debe tener id para actualizarse.');
    }

    final db = await AppDatabase.instance.database;

    return db.update(
      _tableName,
      cliente.toMap(),
      where: 'id = ?',
      whereArgs: [cliente.id],
    );
  }

  Future<int> desactivarCliente(int id) async {
    return _actualizarActivo(id, 0);
  }

  Future<int> reactivarCliente(int id) async {
    return _actualizarActivo(id, 1);
  }

  Future<int> _actualizarActivo(int id, int activo) async {
    final db = await AppDatabase.instance.database;

    return db.update(
      _tableName,
      {'activo': activo},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
