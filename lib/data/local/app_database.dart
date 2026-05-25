import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  static const String databaseName = 'kalex_ruta.db';
  static const int databaseVersion = 21;

  Database? _database;

  Future<Database> get database async {
    if (_database != null) {
      return _database!;
    }

    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final databasePath = await getDatabasesPath();
    final path = join(databasePath, databaseName);

    return openDatabase(
      path,
      version: databaseVersion,
      onCreate: _createDatabase,
      onUpgrade: _upgradeDatabase,
    );
  }

  Future<void> _createDatabase(Database db, int version) async {
    await db.execute('''
      CREATE TABLE rutas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha_inicio TEXT NOT NULL,
        fecha_fin TEXT,
        estado TEXT NOT NULL DEFAULT 'abierta',
        total_ventas INTEGER DEFAULT 0,
        total_monto REAL DEFAULT 0,
        total_efectivo REAL DEFAULT 0,
        total_transferencia REAL DEFAULT 0,
        total_credito REAL DEFAULT 0,
        total_cobrado REAL DEFAULT 0,
        total_cobranza REAL DEFAULT 0,
        total_cobranza_efectivo REAL DEFAULT 0,
        total_cobranza_transferencia REAL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE ruta_stock (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        ruta_id INTEGER NOT NULL,
        producto_id INTEGER NOT NULL,
        nombre_producto TEXT NOT NULL,
        stock_inicial INTEGER NOT NULL,
        stock_final INTEGER DEFAULT 0,
        cantidad_vendida INTEGER DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE productos (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        codigo TEXT,
        nombre TEXT NOT NULL,
        precio REAL NOT NULL,
        stock INTEGER NOT NULL,
        activo INTEGER DEFAULT 1
      )
    ''');

    await _createProductosCodigoUniqueIndex(db);
    await _createStockProductoTable(db);

    await db.execute('''
      CREATE TABLE clientes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nombre TEXT NOT NULL,
        rfc TEXT,
        ubicacion TEXT,
        tiene_credito INTEGER DEFAULT 0,
        limite_credito REAL DEFAULT 0,
        activo INTEGER DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE ventas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha TEXT NOT NULL,
        total REAL NOT NULL,
        metodo_pago TEXT,
        estado TEXT DEFAULT 'pagada',
        ruta_id INTEGER,
        cliente_id INTEGER,
        cliente_nombre TEXT,
        credito_anterior REAL DEFAULT 0,
        credito_resultante REAL DEFAULT 0,
        limite_credito_cliente REAL DEFAULT 0
      )
    ''');

    await db.execute('''
      CREATE TABLE detalle_ventas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        venta_id INTEGER NOT NULL,
        producto_id INTEGER NOT NULL,
        nombre_producto TEXT NOT NULL,
        cantidad INTEGER NOT NULL,
        precio_unitario REAL NOT NULL,
        subtotal REAL NOT NULL
      )
    ''');

    await _createReposicionesCaducidadTables(db);

    await db.execute('''
      CREATE TABLE abonos_credito (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        cliente_id INTEGER NOT NULL,
        venta_id INTEGER,
        ruta_id INTEGER,
        fecha TEXT NOT NULL,
        monto REAL NOT NULL,
        metodo_pago TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE configuracion_negocio (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        nombre_negocio TEXT,
        rfc TEXT,
        telefono TEXT,
        direccion TEXT,
        mensaje_ticket TEXT,
        nombre_ruta TEXT,
        moneda TEXT DEFAULT '\$',
        admin_pin TEXT DEFAULT '1234'
      )
    ''');

    await db.execute('''
      CREATE TABLE configuracion_impresora (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        nombre_impresora TEXT,
        direccion_impresora TEXT
      )
    ''');

    await _createConfiguracionesSistemaTable(db);
    await _insertConfiguracionesSistemaDefaults(db);
  }

  Future<void> _upgradeDatabase(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS rutas (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          fecha_inicio TEXT NOT NULL,
          fecha_fin TEXT,
          estado TEXT NOT NULL DEFAULT 'abierta',
          total_ventas INTEGER DEFAULT 0,
          total_monto REAL DEFAULT 0
        )
      ''');

      await db.execute('ALTER TABLE ventas ADD COLUMN ruta_id INTEGER');
    }

    if (oldVersion < 3) {
      await _createProductosCodigoUniqueIndex(db);
    }

    if (oldVersion < 4) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS ruta_stock (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          ruta_id INTEGER NOT NULL,
          producto_id INTEGER NOT NULL,
          nombre_producto TEXT NOT NULL,
          stock_inicial INTEGER NOT NULL,
          stock_final INTEGER DEFAULT 0,
          cantidad_vendida INTEGER DEFAULT 0
        )
      ''');
    }

    if (oldVersion < 5) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS clientes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          nombre TEXT NOT NULL,
          rfc TEXT,
          ubicacion TEXT,
          tiene_credito INTEGER DEFAULT 0,
          limite_credito REAL DEFAULT 0,
          activo INTEGER DEFAULT 1
        )
      ''');
    }

    if (oldVersion < 6) {
      await _addVentasClientesColumns(db);
    }

    if (oldVersion < 7) {
      await _addVentasClientesColumns(db);
    }

    if (oldVersion < 8) {
      await _addVentasCreditoColumns(db);
    }

    if (oldVersion < 9) {
      await _addRutasTotalesPagoColumns(db);
    }

    if (oldVersion < 10) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS abonos_credito (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          cliente_id INTEGER NOT NULL,
          venta_id INTEGER,
          ruta_id INTEGER,
          fecha TEXT NOT NULL,
          monto REAL NOT NULL,
          metodo_pago TEXT NOT NULL
        )
      ''');
    }

    if (oldVersion < 11) {
      await _addRutasCobranzaColumns(db);
    }

    if (oldVersion < 12) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS configuracion_negocio (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          nombre_negocio TEXT,
          rfc TEXT,
          telefono TEXT,
          direccion TEXT,
          mensaje_ticket TEXT,
          nombre_ruta TEXT,
          moneda TEXT DEFAULT '\$'
        )
      ''');
    }

    if (oldVersion < 13) {
      await _addColumnIfMissing(
        db,
        tableName: 'configuracion_negocio',
        columnName: 'admin_pin',
        columnDefinition: "admin_pin TEXT DEFAULT '1234'",
      );
    }

    if (oldVersion < 14) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS configuracion_impresora (
          id INTEGER PRIMARY KEY CHECK (id = 1),
          nombre_impresora TEXT,
          direccion_impresora TEXT
        )
      ''');
    }

    if (oldVersion < 15) {
      await _createReposicionesCaducidadTables(db);
    }

    if (oldVersion < 16) {
      await _migrateReposicionesCaducidadIdsToText(db);
    }

    if (oldVersion < 17) {
      await _createConfiguracionesSistemaTable(db);
      await _insertConfiguracionesSistemaDefaults(db);
    }

    if (oldVersion < 18) {
      await _createStockProductoTable(db);
      await _seedStockProductoFromProductos(db);
    }

    if (oldVersion < 19) {
      await _normalizarModoInventarioIlimitado(db);
    }

    if (oldVersion < 20) {
      await _insertPinesSeparadosDefaults(db);
      await _migrarAdminPinAConfiguraciones(db);
    }

    if (oldVersion < 21) {
      await _addReposicionesClienteColumns(db);
    }
  }

  Future<void> _addVentasClientesColumns(DatabaseExecutor db) async {
    await _addColumnIfMissing(
      db,
      tableName: 'ventas',
      columnName: 'cliente_id',
      columnDefinition: 'cliente_id INTEGER',
    );
    await _addColumnIfMissing(
      db,
      tableName: 'ventas',
      columnName: 'cliente_nombre',
      columnDefinition: 'cliente_nombre TEXT',
    );
  }

  Future<void> _addVentasCreditoColumns(DatabaseExecutor db) async {
    await _addColumnIfMissing(
      db,
      tableName: 'ventas',
      columnName: 'credito_anterior',
      columnDefinition: 'credito_anterior REAL DEFAULT 0',
    );
    await _addColumnIfMissing(
      db,
      tableName: 'ventas',
      columnName: 'credito_resultante',
      columnDefinition: 'credito_resultante REAL DEFAULT 0',
    );
    await _addColumnIfMissing(
      db,
      tableName: 'ventas',
      columnName: 'limite_credito_cliente',
      columnDefinition: 'limite_credito_cliente REAL DEFAULT 0',
    );
  }

  Future<void> _addRutasTotalesPagoColumns(DatabaseExecutor db) async {
    await _addColumnIfMissing(
      db,
      tableName: 'rutas',
      columnName: 'total_efectivo',
      columnDefinition: 'total_efectivo REAL DEFAULT 0',
    );
    await _addColumnIfMissing(
      db,
      tableName: 'rutas',
      columnName: 'total_transferencia',
      columnDefinition: 'total_transferencia REAL DEFAULT 0',
    );
    await _addColumnIfMissing(
      db,
      tableName: 'rutas',
      columnName: 'total_credito',
      columnDefinition: 'total_credito REAL DEFAULT 0',
    );
    await _addColumnIfMissing(
      db,
      tableName: 'rutas',
      columnName: 'total_cobrado',
      columnDefinition: 'total_cobrado REAL DEFAULT 0',
    );
  }

  Future<void> _addRutasCobranzaColumns(DatabaseExecutor db) async {
    await _addColumnIfMissing(
      db,
      tableName: 'rutas',
      columnName: 'total_cobranza',
      columnDefinition: 'total_cobranza REAL DEFAULT 0',
    );
    await _addColumnIfMissing(
      db,
      tableName: 'rutas',
      columnName: 'total_cobranza_efectivo',
      columnDefinition: 'total_cobranza_efectivo REAL DEFAULT 0',
    );
    await _addColumnIfMissing(
      db,
      tableName: 'rutas',
      columnName: 'total_cobranza_transferencia',
      columnDefinition: 'total_cobranza_transferencia REAL DEFAULT 0',
    );
  }

  Future<void> _addColumnIfMissing(
    DatabaseExecutor db, {
    required String tableName,
    required String columnName,
    required String columnDefinition,
  }) async {
    final columns = await db.rawQuery('PRAGMA table_info($tableName)');
    final exists = columns.any((column) => column['name'] == columnName);

    if (!exists) {
      await db.execute('ALTER TABLE $tableName ADD COLUMN $columnDefinition');
    }
  }

  Future<void> _createProductosCodigoUniqueIndex(DatabaseExecutor db) async {
    try {
      await db.execute('''
        CREATE UNIQUE INDEX IF NOT EXISTS idx_productos_codigo_unique
        ON productos (codigo)
        WHERE codigo IS NOT NULL AND TRIM(codigo) <> ''
      ''');
    } on DatabaseException {
      // En bases existentes con codigos duplicados, no se elimina informacion.
      // La validacion en ProductoRepository evita nuevos duplicados.
    }
  }

  Future<void> _createStockProductoTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS stock_producto (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        producto_id TEXT NOT NULL,
        ubicacion TEXT NOT NULL,
        cantidad INTEGER NOT NULL DEFAULT 0,
        fecha_actualizacion TEXT
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX IF NOT EXISTS idx_stock_producto_producto_ubicacion
      ON stock_producto (producto_id, ubicacion)
    ''');
  }

  Future<void> _seedStockProductoFromProductos(DatabaseExecutor db) async {
    final ahora = DateTime.now().toIso8601String();

    // El campo productos.stock se conserva por compatibilidad. La nueva tabla
    // inicia con ese valor en ubicacion ruta para que fases futuras puedan
    // migrar la lectura de inventario sin perder existencias actuales.
    await db.execute(
      '''
      INSERT OR IGNORE INTO stock_producto (
        producto_id,
        ubicacion,
        cantidad,
        fecha_actualizacion
      )
      SELECT
        COALESCE(NULLIF(TRIM(codigo), ''), CAST(id AS TEXT)),
        'ruta',
        stock,
        ?
      FROM productos
      ''',
      [ahora],
    );
  }

  Future<void> _createReposicionesCaducidadTables(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS reposiciones_caducidad (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        fecha TEXT NOT NULL,
        ruta_id INTEGER,
        cliente_id INTEGER,
        cliente_nombre TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS detalle_reposiciones_caducidad (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        reposicion_id INTEGER NOT NULL,
        articulo_caducado_id TEXT NOT NULL,
        nombre_articulo_caducado TEXT NOT NULL,
        cantidad_caducada INTEGER NOT NULL,
        motivo TEXT,
        articulo_entregado_id TEXT NOT NULL,
        nombre_articulo_entregado TEXT NOT NULL,
        cantidad_entregada INTEGER NOT NULL
      )
    ''');
  }

  Future<void> _migrateReposicionesCaducidadIdsToText(
    DatabaseExecutor db,
  ) async {
    if (!await _tableExists(db, 'detalle_reposiciones_caducidad')) {
      await _createReposicionesCaducidadTables(db);
      return;
    }

    await db.execute(
      'ALTER TABLE detalle_reposiciones_caducidad '
      'RENAME TO detalle_reposiciones_caducidad_old',
    );

    await _createReposicionesCaducidadTables(db);

    await db.execute('''
      INSERT INTO detalle_reposiciones_caducidad (
        id,
        reposicion_id,
        articulo_caducado_id,
        nombre_articulo_caducado,
        cantidad_caducada,
        motivo,
        articulo_entregado_id,
        nombre_articulo_entregado,
        cantidad_entregada
      )
      SELECT
        id,
        reposicion_id,
        CAST(articulo_caducado_id AS TEXT),
        nombre_articulo_caducado,
        cantidad_caducada,
        motivo,
        CAST(articulo_entregado_id AS TEXT),
        nombre_articulo_entregado,
        cantidad_entregada
      FROM detalle_reposiciones_caducidad_old
    ''');

    await db.execute('DROP TABLE detalle_reposiciones_caducidad_old');
  }

  Future<void> _createConfiguracionesSistemaTable(DatabaseExecutor db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS configuraciones (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        clave TEXT NOT NULL UNIQUE,
        valor TEXT NOT NULL
      )
    ''');
  }

  Future<void> _insertConfiguracionesSistemaDefaults(
    DatabaseExecutor db,
  ) async {
    // INSERT OR IGNORE conserva valores existentes y solo completa faltantes.
    const defaults = {
      'modo_inventario': 'controlado',
      'usar_password': '1',
      'corte_solo_patron': '1',
      'pin_operativo': '1234',
      'pin_admin': '0000',
    };

    for (final entry in defaults.entries) {
      await db.insert('configuraciones', {
        'clave': entry.key,
        'valor': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _normalizarModoInventarioIlimitado(DatabaseExecutor db) async {
    await db.update(
      'configuraciones',
      {'valor': 'sin_inventario'},
      where: 'clave = ? AND valor = ?',
      whereArgs: ['modo_inventario', 'ilimitado'],
    );
  }

  Future<void> _insertPinesSeparadosDefaults(DatabaseExecutor db) async {
    final defaults = {'pin_operativo': '1234', 'pin_admin': '0000'};

    for (final entry in defaults.entries) {
      await db.insert('configuraciones', {
        'clave': entry.key,
        'valor': entry.value,
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    }
  }

  Future<void> _migrarAdminPinAConfiguraciones(DatabaseExecutor db) async {
    final configuracion = await db.query(
      'configuracion_negocio',
      columns: ['admin_pin'],
      where: 'id = ?',
      whereArgs: [1],
      limit: 1,
    );

    if (configuracion.isEmpty) {
      return;
    }

    final adminPin = configuracion.first['admin_pin'] as String?;

    if (adminPin == null || adminPin.trim().isEmpty) {
      return;
    }

    await db.insert('configuraciones', {
      'clave': 'pin_admin',
      'valor': adminPin.trim(),
    }, conflictAlgorithm: ConflictAlgorithm.ignore);
  }

  Future<void> _addReposicionesClienteColumns(DatabaseExecutor db) async {
    await _addColumnIfMissing(
      db,
      tableName: 'reposiciones_caducidad',
      columnName: 'cliente_id',
      columnDefinition: 'cliente_id INTEGER',
    );
    await _addColumnIfMissing(
      db,
      tableName: 'reposiciones_caducidad',
      columnName: 'cliente_nombre',
      columnDefinition: 'cliente_nombre TEXT',
    );
  }

  Future<void> close() async {
    final db = _database;

    if (db != null) {
      await db.close();
      _database = null;
    }
  }

  Future<void> clearAllData() async {
    final db = await database;
    const tables = [
      'abonos_credito',
      'detalle_reposiciones_caducidad',
      'reposiciones_caducidad',
      'stock_producto',
      'ruta_stock',
      'detalle_ventas',
      'ventas',
      'rutas',
      'clientes',
      'productos',
    ];

    await db.transaction((txn) async {
      for (final table in tables) {
        if (await _tableExists(txn, table)) {
          await txn.delete(table);
        }
      }

      if (await _tableExists(txn, 'sqlite_sequence')) {
        await txn.delete(
          'sqlite_sequence',
          where: 'name IN (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          whereArgs: tables,
        );
      }
    });
  }

  Future<bool> _tableExists(DatabaseExecutor db, String tableName) async {
    final result = await db.rawQuery(
      '''
      SELECT name
      FROM sqlite_master
      WHERE type = 'table' AND name = ?
      LIMIT 1
      ''',
      [tableName],
    );

    return result.isNotEmpty;
  }
}
