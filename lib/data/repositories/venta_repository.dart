import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:kalex_ruta/data/models/detalle_venta_model.dart';
import 'package:kalex_ruta/data/models/venta_model.dart';
import 'package:kalex_ruta/data/repositories/configuracion_sistema_repository.dart';
import 'package:kalex_ruta/data/repositories/stock_producto_repository.dart';

class VentaRepository {
  static const String _ventasTable = 'ventas';
  static const String _detalleVentasTable = 'detalle_ventas';
  static const String _productosTable = 'productos';
  static const String _stockProductoTable = 'stock_producto';
  static const String _rutaStockTable = 'ruta_stock';

  Future<int> registrarVenta({
    required VentaModel venta,
    required List<DetalleVentaModel> detalles,
    String modoInventario = ConfiguracionSistemaRepository.modoControlado,
  }) async {
    if (detalles.isEmpty) {
      throw ArgumentError('La venta debe tener al menos un detalle.');
    }

    final db = await AppDatabase.instance.database;
    final inventarioControlado =
        modoInventario == ConfiguracionSistemaRepository.modoControlado;

    return db.transaction((txn) async {
      final cantidadesPorProducto = <int, int>{};

      for (final detalle in detalles) {
        if (detalle.cantidad <= 0) {
          throw ArgumentError('La cantidad vendida debe ser mayor a 0.');
        }

        cantidadesPorProducto.update(
          detalle.productoId,
          (cantidadActual) => cantidadActual + detalle.cantidad,
          ifAbsent: () => detalle.cantidad,
        );
      }

      final stockActualPorProducto = <int, _StockVenta>{};

      for (final entry in cantidadesPorProducto.entries) {
        final productoId = entry.key;
        final cantidadVendida = entry.value;

        final productos = await txn.query(
          _productosTable,
          columns: ['id', 'codigo', 'stock'],
          where: 'id = ? AND activo = ?',
          whereArgs: [productoId, 1],
          limit: 1,
        );

        if (productos.isEmpty) {
          throw StateError(
            'El producto $productoId no existe o no esta activo.',
          );
        }

        if (!inventarioControlado) {
          continue;
        }

        final producto = productos.first;
        final productoStockId = _productoStockId(producto);
        final rutaStock = venta.rutaId == null
            ? <Map<String, Object?>>[]
            : await txn.query(
                _rutaStockTable,
                columns: ['stock_final'],
                where: 'ruta_id = ? AND producto_id = ?',
                whereArgs: [venta.rutaId, productoId],
                limit: 1,
              );
        final stockProducto = await txn.query(
          _stockProductoTable,
          columns: ['cantidad'],
          where: 'producto_id = ? AND ubicacion = ?',
          whereArgs: [productoStockId, StockProductoRepository.ubicacionRuta],
          limit: 1,
        );
        final usaRutaStock = rutaStock.isNotEmpty;
        final usaStockProducto = stockProducto.isNotEmpty;
        final stockActual = usaRutaStock
            ? (rutaStock.first['stock_final'] as int? ?? 0)
            : usaStockProducto
                ? (stockProducto.first['cantidad'] as int? ?? 0)
                : producto['stock'] as int;

        if (stockActual < cantidadVendida) {
          throw StateError('Stock insuficiente para el producto $productoId.');
        }

        stockActualPorProducto[productoId] = _StockVenta(
          productoStockId: productoStockId,
          cantidad: stockActual,
          usaRutaStock: usaRutaStock,
          usaStockProducto: usaStockProducto,
        );
      }

      final ventaMap = venta.toMap();
      ventaMap.remove('id');

      final ventaId = await txn.insert(_ventasTable, ventaMap);

      for (final detalle in detalles) {
        final detalleMap = detalle.toMap();
        detalleMap.remove('id');
        detalleMap['venta_id'] = ventaId;

        await txn.insert(_detalleVentasTable, detalleMap);
      }

      if (!inventarioControlado) {
        return ventaId;
      }

      for (final entry in cantidadesPorProducto.entries) {
        final productoId = entry.key;
        final cantidadVendida = entry.value;
        final stockActual = stockActualPorProducto[productoId]!;
        final nuevoStock = stockActual.cantidad - cantidadVendida;

        if (stockActual.usaRutaStock && venta.rutaId != null) {
          await txn.update(
            _rutaStockTable,
            {'stock_final': nuevoStock},
            where: 'ruta_id = ? AND producto_id = ?',
            whereArgs: [venta.rutaId, productoId],
          );
        }

        if (stockActual.usaStockProducto) {
          await txn.update(
            _stockProductoTable,
            {
              'cantidad': nuevoStock,
              'fecha_actualizacion': DateTime.now().toIso8601String(),
            },
            where: 'producto_id = ? AND ubicacion = ?',
            whereArgs: [
              stockActual.productoStockId,
              StockProductoRepository.ubicacionRuta,
            ],
          );
        } else {
          await txn.insert(_stockProductoTable, {
            'producto_id': stockActual.productoStockId,
            'ubicacion': StockProductoRepository.ubicacionRuta,
            'cantidad': nuevoStock,
            'fecha_actualizacion': DateTime.now().toIso8601String(),
          });
        }

        await txn.update(
          _productosTable,
          {'stock': nuevoStock},
          where: 'id = ?',
          whereArgs: [productoId],
        );
      }

      return ventaId;
    });
  }

  Future<List<VentaModel>> obtenerVentas() async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(_ventasTable, orderBy: 'fecha DESC');

    return maps.map(VentaModel.fromMap).toList();
  }

  Future<List<VentaModel>> buscarVentas(String termino) async {
    final terminoLimpio = termino.trim();

    if (terminoLimpio.isEmpty) {
      return obtenerVentas();
    }

    final db = await AppDatabase.instance.database;
    final numero = num.tryParse(terminoLimpio);
    final likeTermino = '%$terminoLimpio%';

    final maps = await db.rawQuery(
      '''
      SELECT DISTINCT v.*
      FROM $_ventasTable v
      LEFT JOIN $_detalleVentasTable d ON d.venta_id = v.id
      WHERE d.nombre_producto LIKE ? OR v.cliente_nombre LIKE ?
      ${numero == null ? '' : 'OR v.id = ? OR v.ruta_id = ? OR v.total = ?'}
      ORDER BY v.fecha DESC, v.id DESC
      ''',
      numero == null
          ? [likeTermino, likeTermino]
          : [likeTermino, likeTermino, numero.toInt(), numero.toInt(), numero],
    );

    return maps.map(VentaModel.fromMap).toList();
  }

  Future<double> obtenerCreditoPendienteCliente(int clienteId) async {
    final db = await AppDatabase.instance.database;

    final maps = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(total), 0) AS credito_pendiente
      FROM $_ventasTable
      WHERE cliente_id = ?
        AND metodo_pago = ?
        AND estado = ?
      ''',
      [clienteId, 'credito', 'pendiente_credito'],
    );

    return (maps.first['credito_pendiente'] as num? ?? 0).toDouble();
  }

  Future<VentaModel?> obtenerVentaPorId(int id) async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _ventasTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );

    if (maps.isEmpty) {
      return null;
    }

    return VentaModel.fromMap(maps.first);
  }

  Future<List<DetalleVentaModel>> obtenerDetallePorVenta(int ventaId) async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _detalleVentasTable,
      where: 'venta_id = ?',
      whereArgs: [ventaId],
      orderBy: 'id ASC',
    );

    return maps.map(DetalleVentaModel.fromMap).toList();
  }

  String _productoStockId(Map<String, Object?> producto) {
    final codigo = producto['codigo'] as String?;

    if (codigo != null && codigo.trim().isNotEmpty) {
      return codigo.trim();
    }

    return (producto['id'] as int).toString();
  }
}

class _StockVenta {
  const _StockVenta({
    required this.productoStockId,
    required this.cantidad,
    required this.usaRutaStock,
    required this.usaStockProducto,
  });

  final String productoStockId;
  final int cantidad;
  final bool usaRutaStock;
  final bool usaStockProducto;
}
