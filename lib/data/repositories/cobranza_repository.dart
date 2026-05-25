import 'package:kalex_ruta/data/local/app_database.dart';
import 'package:kalex_ruta/data/models/abono_credito_model.dart';
import 'package:kalex_ruta/data/models/venta_model.dart';

class CobranzaRepository {
  static const String _abonosTable = 'abonos_credito';
  static const String _ventasTable = 'ventas';
  static const String _clientesTable = 'clientes';

  Future<List<Map<String, dynamic>>> obtenerClientesConSaldoPendiente() async {
    final db = await AppDatabase.instance.database;

    return db.rawQuery('''
      SELECT
        v.cliente_id,
        COALESCE(c.nombre, v.cliente_nombre, 'Publico general') AS cliente_nombre,
        COALESCE(SUM(v.total), 0) - COALESCE(SUM(a.total_abonado), 0) AS saldo_pendiente
      FROM $_ventasTable v
      LEFT JOIN $_clientesTable c ON c.id = v.cliente_id
      LEFT JOIN (
        SELECT venta_id, SUM(monto) AS total_abonado
        FROM $_abonosTable
        GROUP BY venta_id
      ) a ON a.venta_id = v.id
      WHERE v.metodo_pago = 'credito'
        AND v.estado = 'pendiente_credito'
        AND v.cliente_id IS NOT NULL
      GROUP BY v.cliente_id, cliente_nombre
      HAVING saldo_pendiente > 0
      ORDER BY cliente_nombre ASC
    ''');
  }

  Future<List<VentaModel>> obtenerVentasPendientesPorCliente(int clienteId) async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _ventasTable,
      where: 'cliente_id = ? AND metodo_pago = ? AND estado = ?',
      whereArgs: [clienteId, 'credito', 'pendiente_credito'],
      orderBy: 'fecha ASC, id ASC',
    );

    return maps.map(VentaModel.fromMap).toList();
  }

  Future<double> obtenerSaldoPendienteCliente(int clienteId) async {
    final db = await AppDatabase.instance.database;

    final maps = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(v.total), 0) - COALESCE(SUM(a.total_abonado), 0) AS saldo_pendiente
      FROM $_ventasTable v
      LEFT JOIN (
        SELECT venta_id, SUM(monto) AS total_abonado
        FROM $_abonosTable
        GROUP BY venta_id
      ) a ON a.venta_id = v.id
      WHERE v.cliente_id = ?
        AND v.metodo_pago = 'credito'
        AND v.estado = 'pendiente_credito'
      ''',
      [clienteId],
    );

    return (maps.first['saldo_pendiente'] as num? ?? 0).toDouble();
  }

  Future<int> registrarAbono({
    required int clienteId,
    required int ventaId,
    required double monto,
    required String metodoPago,
    int? rutaId,
  }) async {
    if (monto <= 0) {
      throw ArgumentError('El monto del abono debe ser mayor a 0.');
    }

    if (metodoPago != 'efectivo' && metodoPago != 'transferencia') {
      throw ArgumentError('Metodo de pago de abono no valido.');
    }

    final db = await AppDatabase.instance.database;

    return db.transaction((txn) async {
      final ventas = await txn.query(
        _ventasTable,
        where: 'id = ?',
        whereArgs: [ventaId],
        limit: 1,
      );

      if (ventas.isEmpty) {
        throw StateError('La venta no existe.');
      }

      final venta = VentaModel.fromMap(ventas.first);

      if (venta.clienteId != clienteId) {
        throw StateError('La venta no pertenece al cliente seleccionado.');
      }

      if (venta.estado != 'pendiente_credito' || venta.metodoPago != 'credito') {
        throw StateError('La venta no tiene credito pendiente.');
      }

      final abonos = await txn.rawQuery(
        '''
        SELECT COALESCE(SUM(monto), 0) AS total_abonado
        FROM $_abonosTable
        WHERE venta_id = ?
        ''',
        [ventaId],
      );
      final totalAbonado = (abonos.first['total_abonado'] as num? ?? 0).toDouble();
      final saldoVenta = venta.total - totalAbonado;

      if (monto > saldoVenta) {
        throw StateError('El abono no puede ser mayor al saldo pendiente.');
      }

      final abonoId = await txn.insert(
        _abonosTable,
        AbonoCreditoModel(
          clienteId: clienteId,
          ventaId: ventaId,
          rutaId: rutaId,
          fecha: DateTime.now().toIso8601String(),
          monto: monto,
          metodoPago: metodoPago,
        ).toMap()
          ..remove('id'),
      );

      if (monto >= saldoVenta) {
        await txn.update(
          _ventasTable,
          {'estado': 'pagada'},
          where: 'id = ?',
          whereArgs: [ventaId],
        );
      }

      return abonoId;
    });
  }

  Future<List<AbonoCreditoModel>> obtenerAbonosPorCliente(int clienteId) async {
    final db = await AppDatabase.instance.database;

    final maps = await db.query(
      _abonosTable,
      where: 'cliente_id = ?',
      whereArgs: [clienteId],
      orderBy: 'fecha DESC, id DESC',
    );

    return maps.map(AbonoCreditoModel.fromMap).toList();
  }
}
