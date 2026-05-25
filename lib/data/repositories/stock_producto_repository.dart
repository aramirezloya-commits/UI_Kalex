import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:sqflite/sqflite.dart';

class StockProductoRepository {
  static const String _tableName = 'stock_producto';

  static const String ubicacionBodega = 'bodega';
  static const String ubicacionRuta = 'ruta';

  Future<int> obtenerStock(String productoId, String ubicacion) async {
    final productoIdLimpio = _normalizarProductoId(productoId);
    final ubicacionLimpia = _validarUbicacion(ubicacion);
    final db = await AppDatabase.instance.database;

    await _asegurarRegistroStock(
      db,
      productoId: productoIdLimpio,
      ubicacion: ubicacionLimpia,
    );

    final maps = await db.query(
      _tableName,
      columns: ['cantidad'],
      where: 'producto_id = ? AND ubicacion = ?',
      whereArgs: [productoIdLimpio, ubicacionLimpia],
      limit: 1,
    );

    return maps.first['cantidad'] as int? ?? 0;
  }

  Future<int> obtenerStockTotal(String productoId) async {
    final productoIdLimpio = _normalizarProductoId(productoId);
    final db = await AppDatabase.instance.database;

    await _asegurarRegistroStock(
      db,
      productoId: productoIdLimpio,
      ubicacion: ubicacionBodega,
    );
    await _asegurarRegistroStock(
      db,
      productoId: productoIdLimpio,
      ubicacion: ubicacionRuta,
    );

    final maps = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(cantidad), 0) AS total
      FROM $_tableName
      WHERE producto_id = ?
      ''',
      [productoIdLimpio],
    );

    return maps.first['total'] as int? ?? 0;
  }

  Future<void> actualizarStock(
    String productoId,
    String ubicacion,
    int cantidad,
  ) async {
    _validarCantidadNoNegativa(cantidad);
    final productoIdLimpio = _normalizarProductoId(productoId);
    final ubicacionLimpia = _validarUbicacion(ubicacion);
    final db = await AppDatabase.instance.database;

    await db.transaction((txn) async {
      await _asegurarRegistroStock(
        txn,
        productoId: productoIdLimpio,
        ubicacion: ubicacionLimpia,
      );
      await _actualizarCantidad(
        txn,
        productoId: productoIdLimpio,
        ubicacion: ubicacionLimpia,
        cantidad: cantidad,
      );
    });
  }

  Future<void> incrementarStock(
    String productoId,
    String ubicacion,
    int cantidad,
  ) async {
    _validarCantidadNoNegativa(cantidad);
    final productoIdLimpio = _normalizarProductoId(productoId);
    final ubicacionLimpia = _validarUbicacion(ubicacion);
    final db = await AppDatabase.instance.database;

    await db.transaction((txn) async {
      final stockActual = await _obtenerStockEnTransaccion(
        txn,
        productoId: productoIdLimpio,
        ubicacion: ubicacionLimpia,
      );

      await _actualizarCantidad(
        txn,
        productoId: productoIdLimpio,
        ubicacion: ubicacionLimpia,
        cantidad: stockActual + cantidad,
      );
    });
  }

  Future<void> descontarStock(
    String productoId,
    String ubicacion,
    int cantidad,
  ) async {
    _validarCantidadNoNegativa(cantidad);
    final productoIdLimpio = _normalizarProductoId(productoId);
    final ubicacionLimpia = _validarUbicacion(ubicacion);
    final db = await AppDatabase.instance.database;

    await db.transaction((txn) async {
      final stockActual = await _obtenerStockEnTransaccion(
        txn,
        productoId: productoIdLimpio,
        ubicacion: ubicacionLimpia,
      );
      final nuevoStock = stockActual - cantidad;

      if (nuevoStock < 0) {
        throw StateError(
          'Stock insuficiente para $productoIdLimpio en $ubicacionLimpia.',
        );
      }

      await _actualizarCantidad(
        txn,
        productoId: productoIdLimpio,
        ubicacion: ubicacionLimpia,
        cantidad: nuevoStock,
      );
    });
  }

  Future<bool> existeStockSuficiente(
    String productoId,
    String ubicacion,
    int cantidad,
  ) async {
    _validarCantidadNoNegativa(cantidad);
    final stockActual = await obtenerStock(productoId, ubicacion);

    return stockActual >= cantidad;
  }

  Future<int> _obtenerStockEnTransaccion(
    DatabaseExecutor db, {
    required String productoId,
    required String ubicacion,
  }) async {
    await _asegurarRegistroStock(
      db,
      productoId: productoId,
      ubicacion: ubicacion,
    );

    final maps = await db.query(
      _tableName,
      columns: ['cantidad'],
      where: 'producto_id = ? AND ubicacion = ?',
      whereArgs: [productoId, ubicacion],
      limit: 1,
    );

    return maps.first['cantidad'] as int? ?? 0;
  }

  Future<void> _asegurarRegistroStock(
    DatabaseExecutor db, {
    required String productoId,
    required String ubicacion,
  }) async {
    // Cada producto/ubicacion se crea bajo demanda para simplificar flujos
    // futuros: leer o mover stock no requiere inicializacion previa.
    await db.insert(_tableName, {
      'producto_id': productoId,
      'ubicacion': ubicacion,
      'cantidad': 0,
      'fecha_actualizacion': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> _actualizarCantidad(
    DatabaseExecutor db, {
    required String productoId,
    required String ubicacion,
    required int cantidad,
  }) async {
    _validarCantidadNoNegativa(cantidad);

    await db.update(
      _tableName,
      {
        'cantidad': cantidad,
        'fecha_actualizacion': DateTime.now().toIso8601String(),
      },
      where: 'producto_id = ? AND ubicacion = ?',
      whereArgs: [productoId, ubicacion],
    );
  }

  String _normalizarProductoId(String productoId) {
    final productoIdLimpio = productoId.trim();

    if (productoIdLimpio.isEmpty) {
      throw ArgumentError('El productoId no puede estar vacio.');
    }

    return productoIdLimpio;
  }

  String _validarUbicacion(String ubicacion) {
    final ubicacionLimpia = ubicacion.trim();

    if (ubicacionLimpia != ubicacionBodega &&
        ubicacionLimpia != ubicacionRuta) {
      throw ArgumentError('Ubicacion no valida: $ubicacion.');
    }

    return ubicacionLimpia;
  }

  void _validarCantidadNoNegativa(int cantidad) {
    if (cantidad < 0) {
      throw ArgumentError('La cantidad no puede ser negativa.');
    }
  }
}
