import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:kalex_ruta/data/models/ruta_model.dart';
import 'package:kalex_ruta/data/repositories/stock_producto_repository.dart';
import 'package:sqflite/sqflite.dart';

class RutaRepository {
  static const String _rutasTable = 'rutas';
  static const String _rutaStockTable = 'ruta_stock';
  static const String _productosTable = 'productos';
  static const String _ventasTable = 'ventas';
  static const String _detalleVentasTable = 'detalle_ventas';
  static const String _abonosCreditoTable = 'abonos_credito';
  static const String _stockProductoTable = 'stock_producto';
  static const String _reposicionesCaducidadTable = 'reposiciones_caducidad';
  static const String _detalleReposicionesCaducidadTable =
      'detalle_reposiciones_caducidad';

  Future<RutaModel?> obtenerRutaActiva() async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _rutasTable,
      where: 'estado = ?',
      whereArgs: ['abierta'],
      orderBy: 'id DESC',
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return RutaModel.fromMap(maps.first);
  }

  Future<int> iniciarRuta({Map<int, int>? stockInicialPorProducto}) async {
    final rutaActiva = await obtenerRutaActiva();

    if (rutaActiva != null) {
      throw StateError('Ya existe una ruta abierta.');
    }

    final db = await AppDatabase.instance.database;

    return db.transaction((txn) async {
      final rutaMap = RutaModel(
        fechaInicio: DateTime.now().toIso8601String(),
      ).toMap()
        ..remove('id');

      final rutaId = await txn.insert(_rutasTable, rutaMap);
      final productos = await txn.query(
        _productosTable,
        columns: ['id', 'codigo', 'nombre', 'stock'],
        where: 'activo = ?',
        whereArgs: [1],
        orderBy: 'nombre ASC',
      );

      if (stockInicialPorProducto == null) {
        return rutaId;
      }

      final ahora = DateTime.now().toIso8601String();

      for (final producto in productos) {
        final productoId = producto['id'] as int;
        final stockInicial = stockInicialPorProducto[productoId] ?? 0;

        if (stockInicial < 0) {
          throw ArgumentError('El stock inicial no puede ser negativo.');
        }

        await txn.insert(_rutaStockTable, {
          'ruta_id': rutaId,
          'producto_id': productoId,
          'nombre_producto': producto['nombre'],
          'stock_inicial': stockInicial,
          'stock_final': stockInicial,
          'cantidad_vendida': 0,
        });

        await txn.update(
          _productosTable,
          {'stock': stockInicial},
          where: 'id = ?',
          whereArgs: [productoId],
        );

        await txn.insert(
          _stockProductoTable,
          {
            'producto_id': _productoStockId(producto),
            'ubicacion': StockProductoRepository.ubicacionRuta,
            'cantidad': stockInicial,
            'fecha_actualizacion': ahora,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      return rutaId;
    });
  }

  Future<void> cerrarRuta(int rutaId) async {
    final db = await AppDatabase.instance.database;

    await db.transaction((txn) async {
      final resumen = await txn.rawQuery(
        '''
        SELECT
          COUNT(*) AS total_ventas,
          COALESCE(SUM(total), 0) AS total_monto,
          COALESCE(SUM(CASE WHEN metodo_pago = 'efectivo' THEN total ELSE 0 END), 0) AS total_efectivo,
          COALESCE(SUM(CASE WHEN metodo_pago = 'transferencia' THEN total ELSE 0 END), 0) AS total_transferencia,
          COALESCE(SUM(CASE WHEN metodo_pago = 'credito' THEN total ELSE 0 END), 0) AS total_credito
        FROM $_ventasTable
        WHERE ruta_id = ?
        ''',
        [rutaId],
      );

      final totalVentas = resumen.first['total_ventas'] as int? ?? 0;
      final totalMonto = (resumen.first['total_monto'] as num? ?? 0).toDouble();
      final totalEfectivo =
          (resumen.first['total_efectivo'] as num? ?? 0).toDouble();
      final totalTransferencia =
          (resumen.first['total_transferencia'] as num? ?? 0).toDouble();
      final totalCredito =
          (resumen.first['total_credito'] as num? ?? 0).toDouble();
      final resumenCobranza = await txn.rawQuery(
        '''
        SELECT
          COALESCE(SUM(monto), 0) AS total_cobranza,
          COALESCE(SUM(CASE WHEN metodo_pago = 'efectivo' THEN monto ELSE 0 END), 0) AS total_cobranza_efectivo,
          COALESCE(SUM(CASE WHEN metodo_pago = 'transferencia' THEN monto ELSE 0 END), 0) AS total_cobranza_transferencia
        FROM $_abonosCreditoTable
        WHERE ruta_id = ?
        ''',
        [rutaId],
      );
      final totalCobranza =
          (resumenCobranza.first['total_cobranza'] as num? ?? 0).toDouble();
      final totalCobranzaEfectivo =
          (resumenCobranza.first['total_cobranza_efectivo'] as num? ?? 0)
              .toDouble();
      final totalCobranzaTransferencia =
          (resumenCobranza.first['total_cobranza_transferencia'] as num? ?? 0)
              .toDouble();
      final totalCobrado = totalEfectivo + totalTransferencia + totalCobranza;
      final vendidos = await txn.rawQuery(
        '''
        SELECT d.producto_id, COALESCE(SUM(d.cantidad), 0) AS cantidad_vendida
        FROM $_detalleVentasTable d
        INNER JOIN $_ventasTable v ON v.id = d.venta_id
        WHERE v.ruta_id = ?
        GROUP BY d.producto_id
        ''',
        [rutaId],
      );
      final vendidosPorProducto = <int, int>{};

      for (final vendido in vendidos) {
        vendidosPorProducto[vendido['producto_id'] as int] =
            vendido['cantidad_vendida'] as int? ?? 0;
      }

      final inventarioRuta = await txn.query(
        _rutaStockTable,
        columns: ['producto_id', 'stock_final'],
        where: 'ruta_id = ?',
        whereArgs: [rutaId],
      );

      for (final item in inventarioRuta) {
        final productoId = item['producto_id'] as int;
        final cantidadVendida = vendidosPorProducto[productoId] ?? 0;
        final stockFinal = item['stock_final'] as int? ?? 0;

        await txn.update(
          _rutaStockTable,
          {
            'cantidad_vendida': cantidadVendida,
            'stock_final': stockFinal,
          },
          where: 'ruta_id = ? AND producto_id = ?',
          whereArgs: [rutaId, productoId],
        );
      }

      await txn.update(
        _rutasTable,
        {
          'fecha_fin': DateTime.now().toIso8601String(),
          'estado': 'cerrada',
          'total_ventas': totalVentas,
          'total_monto': totalMonto,
          'total_efectivo': totalEfectivo,
          'total_transferencia': totalTransferencia,
          'total_credito': totalCredito,
          'total_cobrado': totalCobrado,
          'total_cobranza': totalCobranza,
          'total_cobranza_efectivo': totalCobranzaEfectivo,
          'total_cobranza_transferencia': totalCobranzaTransferencia,
        },
        where: 'id = ? AND estado = ?',
        whereArgs: [rutaId, 'abierta'],
      );
    });
  }

  Future<List<RutaModel>> obtenerRutas() async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _rutasTable,
      orderBy: 'id DESC',
    );

    return maps.map(RutaModel.fromMap).toList();
  }

  Future<Map<String, dynamic>> obtenerResumenRuta(int rutaId) async {
    final db = await AppDatabase.instance.database;

    final resumen = await db.rawQuery(
      '''
      SELECT
        COUNT(*) AS total_ventas,
        COALESCE(SUM(total), 0) AS total_monto,
        COALESCE(SUM(CASE WHEN metodo_pago = 'efectivo' THEN total ELSE 0 END), 0) AS total_efectivo,
        COALESCE(SUM(CASE WHEN metodo_pago = 'transferencia' THEN total ELSE 0 END), 0) AS total_transferencia,
        COALESCE(SUM(CASE WHEN metodo_pago = 'credito' THEN total ELSE 0 END), 0) AS total_credito
      FROM $_ventasTable
      WHERE ruta_id = ?
      ''',
      [rutaId],
    );
    final totalEfectivo =
        (resumen.first['total_efectivo'] as num? ?? 0).toDouble();
    final totalTransferencia =
        (resumen.first['total_transferencia'] as num? ?? 0).toDouble();
    final totalCredito =
        (resumen.first['total_credito'] as num? ?? 0).toDouble();
    final resumenCobranza = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(monto), 0) AS total_cobranza,
        COALESCE(SUM(CASE WHEN metodo_pago = 'efectivo' THEN monto ELSE 0 END), 0) AS total_cobranza_efectivo,
        COALESCE(SUM(CASE WHEN metodo_pago = 'transferencia' THEN monto ELSE 0 END), 0) AS total_cobranza_transferencia
      FROM $_abonosCreditoTable
      WHERE ruta_id = ?
      ''',
      [rutaId],
    );
    final totalCobranza =
        (resumenCobranza.first['total_cobranza'] as num? ?? 0).toDouble();
    final totalCobranzaEfectivo =
        (resumenCobranza.first['total_cobranza_efectivo'] as num? ?? 0)
            .toDouble();
    final totalCobranzaTransferencia =
        (resumenCobranza.first['total_cobranza_transferencia'] as num? ?? 0)
            .toDouble();

    return {
      'ruta_id': rutaId,
      'total_ventas': resumen.first['total_ventas'] as int? ?? 0,
      'total_monto': (resumen.first['total_monto'] as num? ?? 0).toDouble(),
      'total_efectivo': totalEfectivo,
      'total_transferencia': totalTransferencia,
      'total_credito': totalCredito,
      'total_cobranza': totalCobranza,
      'total_cobranza_efectivo': totalCobranzaEfectivo,
      'total_cobranza_transferencia': totalCobranzaTransferencia,
      'total_cobrado': totalEfectivo + totalTransferencia + totalCobranza,
    };
  }

  Future<List<Map<String, dynamic>>> obtenerReporteInventarioRuta(
    int rutaId,
  ) async {
    final db = await AppDatabase.instance.database;

    return db.rawQuery(
      '''
      SELECT
        rs.producto_id,
        rs.nombre_producto,
        rs.stock_inicial,
        rs.cantidad_vendida,
        COALESCE(rep.cantidad_repuesta, 0) AS cantidad_repuesta,
        (
          rs.stock_inicial
          - rs.cantidad_vendida
          - COALESCE(rep.cantidad_repuesta, 0)
        ) AS stock_final
      FROM $_rutaStockTable rs
      LEFT JOIN (
        SELECT
          p.id AS producto_id,
          COALESCE(SUM(d.cantidad_entregada), 0) AS cantidad_repuesta
        FROM $_detalleReposicionesCaducidadTable d
        INNER JOIN $_reposicionesCaducidadTable r ON r.id = d.reposicion_id
        INNER JOIN $_productosTable p ON p.codigo = d.articulo_entregado_id
        WHERE r.ruta_id = ?
        GROUP BY p.id
      ) rep ON rep.producto_id = rs.producto_id
      WHERE rs.ruta_id = ?
      ORDER BY rs.nombre_producto ASC
      ''',
      [rutaId, rutaId],
    );
  }

  String _productoStockId(Map<String, Object?> producto) {
    final codigo = producto['codigo'] as String?;

    if (codigo != null && codigo.trim().isNotEmpty) {
      return codigo.trim();
    }

    return (producto['id'] as int).toString();
  }
}
