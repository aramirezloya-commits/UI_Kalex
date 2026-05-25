import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:kalex_ruta/data/models/producto_model.dart';
import 'package:kalex_ruta/data/repositories/stock_producto_repository.dart';

class ProductoRepository {
  static const String _tableName = 'productos';
  final _stockProductoRepository = StockProductoRepository();

  Future<int> insertarProducto(ProductoModel producto) async {
    final db = await AppDatabase.instance.database;

    final productoId = await db.insert(_tableName, producto.toMap());
    await _stockProductoRepository.actualizarStock(
      _productoStockId(producto, productoId),
      StockProductoRepository.ubicacionRuta,
      producto.stock,
    );

    return productoId;
  }

  Future<List<ProductoModel>> obtenerProductosActivos() async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _tableName,
      where: 'activo = ?',
      whereArgs: [1],
      orderBy: 'nombre ASC',
    );

    return maps.map(ProductoModel.fromMap).toList();
  }

  Future<ProductoModel?> obtenerProductoPorId(int id) async {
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

    return ProductoModel.fromMap(maps.first);
  }

  Future<ProductoModel?> obtenerProductoPorCodigo(
    String codigo, {
    bool soloActivos = true,
  }) async {
    final codigoLimpio = codigo.trim();

    if (codigoLimpio.isEmpty) {
      return null;
    }

    final db = await AppDatabase.instance.database;
    final whereParts = ['codigo = ?'];
    final whereArgs = <Object>[codigoLimpio];

    if (soloActivos) {
      whereParts.add('activo = ?');
      whereArgs.add(1);
    }

    final maps = await db.query(
      _tableName,
      where: whereParts.join(' AND '),
      whereArgs: whereArgs,
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return ProductoModel.fromMap(maps.first);
  }

  Future<bool> existeCodigoProducto(String codigo, {int? excluirId}) async {
    final codigoLimpio = codigo.trim();

    if (codigoLimpio.isEmpty) {
      return false;
    }

    final db = await AppDatabase.instance.database;
    final whereParts = ['codigo = ?'];
    final whereArgs = <Object>[codigoLimpio];

    if (excluirId != null) {
      whereParts.add('id != ?');
      whereArgs.add(excluirId);
    }

    final maps = await db.query(
      _tableName,
      columns: ['id'],
      where: whereParts.join(' AND '),
      whereArgs: whereArgs,
      limit: 1,
    );

    return maps.isNotEmpty;
  }

  Future<List<ProductoModel>> buscarProductos(String termino) async {
    final terminoLimpio = termino.trim();

    if (terminoLimpio.isEmpty) {
      return obtenerProductosActivos();
    }

    final db = await AppDatabase.instance.database;
    final id = int.tryParse(terminoLimpio);
    final likeTermino = '%$terminoLimpio%';

    final maps = await db.query(
      _tableName,
      where: id == null
          ? 'activo = ? AND (codigo LIKE ? OR nombre LIKE ?)'
          : 'activo = ? AND (id = ? OR codigo LIKE ? OR nombre LIKE ?)',
      whereArgs: id == null
          ? [1, likeTermino, likeTermino]
          : [1, id, likeTermino, likeTermino],
      orderBy: 'nombre ASC',
    );

    return maps.map(ProductoModel.fromMap).toList();
  }

  Future<List<ProductoModel>> buscarProductosPorEstado(
    String termino, {
    int? activo,
  }) async {
    final terminoLimpio = termino.trim();
    final db = await AppDatabase.instance.database;
    final id = int.tryParse(terminoLimpio);
    final likeTermino = '%$terminoLimpio%';
    final whereParts = <String>[];
    final whereArgs = <Object>[];

    if (activo != null) {
      whereParts.add('activo = ?');
      whereArgs.add(activo);
    }

    if (terminoLimpio.isNotEmpty) {
      if (id == null) {
        whereParts.add('(codigo LIKE ? OR nombre LIKE ?)');
        whereArgs.addAll([likeTermino, likeTermino]);
      } else {
        whereParts.add('(id = ? OR codigo LIKE ? OR nombre LIKE ?)');
        whereArgs.addAll([id, likeTermino, likeTermino]);
      }
    }

    final maps = await db.query(
      _tableName,
      where: whereParts.isEmpty ? null : whereParts.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'nombre ASC',
    );

    return maps.map(ProductoModel.fromMap).toList();
  }

  Future<int> actualizarProducto(ProductoModel producto) async {
    if (producto.id == null) {
      throw ArgumentError('El producto debe tener id para actualizarse.');
    }

    final db = await AppDatabase.instance.database;

    final actualizados = await db.update(
      _tableName,
      producto.toMap(),
      where: 'id = ?',
      whereArgs: [producto.id],
    );

    await _stockProductoRepository.actualizarStock(
      _productoStockId(producto, producto.id!),
      StockProductoRepository.ubicacionRuta,
      producto.stock,
    );

    return actualizados;
  }

  Future<int> actualizarStock(int id, int nuevoStock) async {
    if (nuevoStock < 0) {
      throw ArgumentError('El stock no puede ser menor que 0.');
    }

    final db = await AppDatabase.instance.database;
    final producto = await obtenerProductoPorId(id);

    final actualizados = await db.update(
      _tableName,
      {'stock': nuevoStock},
      where: 'id = ?',
      whereArgs: [id],
    );

    if (producto != null) {
      await _stockProductoRepository.actualizarStock(
        _productoStockId(producto, id),
        StockProductoRepository.ubicacionRuta,
        nuevoStock,
      );
    }

    return actualizados;
  }

  Future<int> desactivarProducto(int id) async {
    final db = await AppDatabase.instance.database;

    return db.update(
      _tableName,
      {'activo': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> reactivarProducto(int id) async {
    return actualizarActivo(id, 1);
  }

  Future<int> actualizarActivo(int id, int activo) async {
    if (activo != 0 && activo != 1) {
      throw ArgumentError('El estado activo debe ser 0 o 1.');
    }

    final db = await AppDatabase.instance.database;

    return db.update(
      _tableName,
      {'activo': activo},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  String _productoStockId(ProductoModel producto, int id) {
    final codigo = producto.codigo;

    if (codigo != null && codigo.trim().isNotEmpty) {
      return codigo.trim();
    }

    return id.toString();
  }
}
