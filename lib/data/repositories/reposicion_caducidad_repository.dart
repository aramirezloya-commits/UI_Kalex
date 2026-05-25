import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:kalex_ruta/data/models/detalle_reposicion_caducidad_model.dart';
import 'package:kalex_ruta/data/models/reposicion_caducidad_model.dart';
import 'package:kalex_ruta/data/repositories/configuracion_sistema_repository.dart';
import 'package:kalex_ruta/data/repositories/stock_producto_repository.dart';
import 'package:sqflite/sqflite.dart';

class ReposicionCaducidadRepository {
  static const String _reposicionesTable = 'reposiciones_caducidad';
  static const String _detalleReposicionesTable =
      'detalle_reposiciones_caducidad';
  static const String _productosTable = 'productos';
  static const String _rutaStockTable = 'ruta_stock';
  static const String _stockProductoTable = 'stock_producto';
  static const String _ventasTable = 'ventas';
  static const String _detalleVentasTable = 'detalle_ventas';

  Future<int> registrarReposicion({
    required ReposicionCaducidadModel reposicion,
    required List<DetalleReposicionCaducidadModel> detalles,
    String modoInventario = ConfiguracionSistemaRepository.modoControlado,
  }) async {
    if (detalles.isEmpty) {
      throw ArgumentError('La reposicion debe tener al menos un detalle.');
    }

    final db = await AppDatabase.instance.database;
    final inventarioControlado =
        modoInventario == ConfiguracionSistemaRepository.modoControlado;

    return db.transaction((txn) async {
      final cantidadesEntregadasPorProducto = <String, int>{};

      for (final detalle in detalles) {
        if (detalle.cantidadCaducada <= 0 || detalle.cantidadEntregada <= 0) {
          throw ArgumentError('Las cantidades deben ser mayores a 0.');
        }

        final articuloCaducadoId = detalle.articuloCaducadoId.trim();
        final articuloEntregadoId = detalle.articuloEntregadoId.trim();

        if (articuloCaducadoId.isEmpty || articuloEntregadoId.isEmpty) {
          throw ArgumentError('Los IDs de articulos no pueden estar vacios.');
        }

        cantidadesEntregadasPorProducto.update(
          articuloEntregadoId,
          (cantidadActual) => cantidadActual + detalle.cantidadEntregada,
          ifAbsent: () => detalle.cantidadEntregada,
        );

        final productoCaducado = await txn.query(
          _productosTable,
          columns: ['id'],
          where: 'codigo = ?',
          whereArgs: [articuloCaducadoId],
          limit: 1,
        );

        if (productoCaducado.isEmpty) {
          throw StateError(
            'El articulo caducado $articuloCaducadoId no existe.',
          );
        }
      }

      final stockActualPorProducto = <int, int>{};
      final productoIdInternoPorCodigo = <String, int>{};

      for (final entry in cantidadesEntregadasPorProducto.entries) {
        final articuloEntregadoId = entry.key;
        final productos = await txn.query(
          _productosTable,
          columns: ['id', 'codigo', 'stock'],
          where: 'codigo = ? AND activo = ?',
          whereArgs: [articuloEntregadoId, 1],
          limit: 1,
        );

        if (productos.isEmpty) {
          throw StateError(
            'El articulo entregado $articuloEntregadoId no existe o no esta activo.',
          );
        }

        final productoId = productos.first['id'] as int;
        final stockActual = productos.first['stock'] as int;

        stockActualPorProducto[productoId] = stockActual;
        productoIdInternoPorCodigo[articuloEntregadoId] = productoId;
      }

      final reposicionMap = reposicion.toMap();
      reposicionMap.remove('id');

      final reposicionId = await txn.insert(
        _reposicionesTable,
        reposicionMap,
      );

      for (final detalle in detalles) {
        final detalleMap = detalle.toMap();
        detalleMap.remove('id');
        detalleMap['reposicion_id'] = reposicionId;
        detalleMap['articulo_caducado_id'] =
            detalle.articuloCaducadoId.trim();
        detalleMap['articulo_entregado_id'] =
            detalle.articuloEntregadoId.trim();

        await txn.insert(_detalleReposicionesTable, detalleMap);
      }

      if (!inventarioControlado) {
        return reposicionId;
      }

      for (final entry in cantidadesEntregadasPorProducto.entries) {
        final articuloEntregadoId = entry.key;
        final cantidadEntregada = entry.value;
        final productoId = productoIdInternoPorCodigo[articuloEntregadoId]!;
        final stockActual = stockActualPorProducto[productoId]!;
        final rutaStock = reposicion.rutaId == null
            ? <Map<String, Object?>>[]
            : await txn.query(
                _rutaStockTable,
                columns: ['stock_inicial', 'stock_final'],
                where: 'ruta_id = ? AND producto_id = ?',
                whereArgs: [reposicion.rutaId, productoId],
                limit: 1,
              );
        final stockBase = rutaStock.isEmpty
            ? stockActual
            : await _calcularStockDisponibleRuta(
                txn,
                rutaId: reposicion.rutaId!,
                productoId: productoId,
                articuloEntregadoId: articuloEntregadoId,
                cantidadActual: cantidadEntregada,
                stockInicial: rutaStock.first['stock_inicial'] as int? ?? 0,
              );

        if (stockBase <= 0) {
          throw StateError(
            'Stock insuficiente para reponer $articuloEntregadoId. '
            'Disponible: 0.',
          );
        }

        if (cantidadEntregada > stockBase) {
          throw StateError(
            'Stock insuficiente para reponer $articuloEntregadoId. '
            'Disponible: $stockBase, solicitado: $cantidadEntregada.',
          );
        }

        final nuevoStock = stockBase - cantidadEntregada;

        if (rutaStock.isNotEmpty && reposicion.rutaId != null) {
          await txn.update(
            _rutaStockTable,
            {'stock_final': nuevoStock},
            where: 'ruta_id = ? AND producto_id = ?',
            whereArgs: [reposicion.rutaId, productoId],
          );
        }

        await txn.update(
          _productosTable,
          {'stock': nuevoStock},
          where: 'id = ?',
          whereArgs: [productoId],
        );

        await txn.insert(
          _stockProductoTable,
          {
            'producto_id': articuloEntregadoId,
            'ubicacion': StockProductoRepository.ubicacionRuta,
            'cantidad': nuevoStock,
            'fecha_actualizacion': DateTime.now().toIso8601String(),
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      return reposicionId;
    });
  }

  Future<int> _calcularStockDisponibleRuta(
    DatabaseExecutor txn, {
    required int rutaId,
    required int productoId,
    required String articuloEntregadoId,
    required int cantidadActual,
    required int stockInicial,
  }) async {
    final vendidos = await txn.rawQuery(
      '''
      SELECT COALESCE(SUM(d.cantidad), 0) AS cantidad_vendida
      FROM $_detalleVentasTable d
      INNER JOIN $_ventasTable v ON v.id = d.venta_id
      WHERE v.ruta_id = ? AND d.producto_id = ?
      ''',
      [rutaId, productoId],
    );
    final repuestos = await txn.rawQuery(
      '''
      SELECT COALESCE(SUM(d.cantidad_entregada), 0) AS cantidad_repuesta
      FROM $_detalleReposicionesTable d
      INNER JOIN $_reposicionesTable r ON r.id = d.reposicion_id
      WHERE r.ruta_id = ? AND d.articulo_entregado_id = ?
      ''',
      [rutaId, articuloEntregadoId],
    );
    final cantidadVendida =
        (vendidos.first['cantidad_vendida'] as num? ?? 0).toInt();
    final cantidadRepuestaTotal =
        (repuestos.first['cantidad_repuesta'] as num? ?? 0).toInt();
    final cantidadRepuestaPrevia = cantidadRepuestaTotal < cantidadActual
        ? 0
        : cantidadRepuestaTotal - cantidadActual;

    return stockInicial - cantidadVendida - cantidadRepuestaPrevia;
  }

  Future<List<Map<String, dynamic>>> obtenerHistorialReposiciones() async {
    final db = await AppDatabase.instance.database;

    return db.rawQuery('''
      SELECT
        r.id AS reposicion_id,
        r.fecha,
        COALESCE(r.cliente_nombre, 'Publico general') AS cliente_nombre,
        d.articulo_caducado_id AS producto_id,
        d.nombre_articulo_caducado AS nombre_producto,
        d.cantidad_caducada AS cantidad,
        d.motivo
      FROM $_detalleReposicionesTable d
      INNER JOIN $_reposicionesTable r ON r.id = d.reposicion_id
      ORDER BY r.fecha DESC, r.id DESC, d.id ASC
    ''');
  }
}
