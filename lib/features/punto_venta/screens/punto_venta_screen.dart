import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/models/cliente_model.dart';
import 'package:kalex_ruta/data/models/detalle_venta_model.dart';
import 'package:kalex_ruta/data/models/producto_model.dart';
import 'package:kalex_ruta/data/models/venta_model.dart';
import 'package:kalex_ruta/data/repositories/cliente_repository.dart';
import 'package:kalex_ruta/data/repositories/configuracion_sistema_repository.dart';
import 'package:kalex_ruta/data/repositories/producto_repository.dart';
import 'package:kalex_ruta/data/repositories/ruta_repository.dart';
import 'package:kalex_ruta/data/repositories/stock_producto_repository.dart';
import 'package:kalex_ruta/data/repositories/venta_repository.dart';
import 'package:kalex_ruta/routes/app_routes.dart';

class PuntoVentaScreen extends StatefulWidget {
  const PuntoVentaScreen({super.key});

  @override
  State<PuntoVentaScreen> createState() => _PuntoVentaScreenState();
}

class _PuntoVentaScreenState extends State<PuntoVentaScreen> {
  final _clienteRepository = ClienteRepository();
  final _configuracionSistemaRepository = ConfiguracionSistemaRepository();
  final _productoRepository = ProductoRepository();
  final _rutaRepository = RutaRepository();
  final _stockProductoRepository = StockProductoRepository();
  final _ventaRepository = VentaRepository();
  final _busquedaController = TextEditingController();

  List<ProductoModel> _resultados = [];
  final List<_VentaTemporalItem> _ventaTemporal = [];
  final Map<int, int> _stockRutaPorProducto = {};
  ClienteModel? _clienteSeleccionado;
  String _metodoPago = 'efectivo';
  String _modoInventario = ConfiguracionSistemaRepository.modoControlado;
  double? _creditoPendienteCliente;
  bool _buscando = false;
  bool _finalizando = false;

  double get _totalGeneral {
    return _ventaTemporal.fold(0, (total, item) => total + item.subtotal);
  }

  @override
  void initState() {
    super.initState();
    _inicializar();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  bool get _inventarioControlado {
    return _modoInventario == ConfiguracionSistemaRepository.modoControlado;
  }

  String get _mensajeModoInventario {
    return _inventarioControlado
        ? 'Inventario controlado'
        : 'Inventario desactivado';
  }

  Future<void> _inicializar() async {
    final modoInventario = await _configuracionSistemaRepository
        .obtenerModoInventario();

    if (!mounted) {
      return;
    }

    setState(() {
      _modoInventario = modoInventario;
    });

    await _buscarProductos('');
  }

  Future<void> _buscarProductos(String termino) async {
    setState(() {
      _buscando = true;
    });

    final productos = await _productoRepository.buscarProductos(termino);
    final stockRutaPorProducto = await _obtenerStockRutaProductos(productos);
    final productosDisponibles = _filtrarProductosDisponibles(
      productos,
      stockRutaPorProducto,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _resultados = productosDisponibles;
      _stockRutaPorProducto
        ..clear()
        ..addAll(stockRutaPorProducto);
      _buscando = false;
    });
  }

  Future<Map<int, int>> _obtenerStockRutaProductos(
    List<ProductoModel> productos,
  ) async {
    if (!_inventarioControlado) {
      return {};
    }

    final stockPorProducto = <int, int>{};

    for (final producto in productos) {
      final productoId = producto.id;

      if (productoId == null) {
        continue;
      }

      stockPorProducto[productoId] = await _stockProductoRepository
          .obtenerStock(
            _productoStockId(producto),
            StockProductoRepository.ubicacionRuta,
          );
    }

    return stockPorProducto;
  }

  List<ProductoModel> _filtrarProductosDisponibles(
    List<ProductoModel> productos,
    Map<int, int> stockRutaPorProducto,
  ) {
    if (!_inventarioControlado) {
      return productos;
    }

    return productos.where((producto) {
      final productoId = producto.id;

      if (productoId == null) {
        return false;
      }

      return (stockRutaPorProducto[productoId] ?? producto.stock) > 0;
    }).toList();
  }

  String _productoStockId(ProductoModel producto) {
    final codigo = producto.codigo;

    if (codigo != null && codigo.trim().isNotEmpty) {
      return codigo.trim();
    }

    return producto.id.toString();
  }

  int _stockDisponible(ProductoModel producto) {
    if (!_inventarioControlado) {
      return producto.stock;
    }

    return _stockRutaPorProducto[producto.id] ?? producto.stock;
  }

  Future<void> _abrirCapturaCantidad(ProductoModel producto) async {
    final cantidadEnVenta = _cantidadActualEnVenta(producto);
    final cantidad = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _CantidadProductoSheet(
          producto: producto,
          cantidadEnVenta: cantidadEnVenta,
          modoInventario: _modoInventario,
          stockDisponible: _stockDisponible(producto),
        );
      },
    );

    if (cantidad == null) {
      return;
    }

    _agregarProductoAVenta(producto, cantidad);
  }

  int _cantidadActualEnVenta(ProductoModel producto) {
    final index = _ventaTemporal.indexWhere(
      (item) => item.producto.id == producto.id,
    );

    if (index == -1) {
      return 0;
    }

    return _ventaTemporal[index].cantidad;
  }

  Future<void> _abrirSeleccionCliente() async {
    final cliente = await showModalBottomSheet<ClienteModel>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _SeleccionClienteSheet(repository: _clienteRepository);
      },
    );

    if (cliente == null) {
      return;
    }

    setState(() {
      _clienteSeleccionado = cliente;

      if (!_clientePermiteCredito(cliente) && _metodoPago == 'credito') {
        _metodoPago = 'efectivo';
      }
    });

    await _cargarCreditoPendiente();
  }

  void _limpiarCliente() {
    setState(() {
      _clienteSeleccionado = null;
      _creditoPendienteCliente = null;

      if (_metodoPago == 'credito') {
        _metodoPago = 'efectivo';
      }
    });
  }

  bool _clientePermiteCredito(ClienteModel? cliente) {
    return cliente?.tieneCredito == 1;
  }

  List<String> get _metodosPagoDisponibles {
    if (_clientePermiteCredito(_clienteSeleccionado)) {
      return ['efectivo', 'transferencia', 'credito'];
    }

    return ['efectivo', 'transferencia'];
  }

  Future<void> _cargarCreditoPendiente() async {
    final cliente = _clienteSeleccionado;

    if (cliente?.id == null || !_clientePermiteCredito(cliente)) {
      setState(() {
        _creditoPendienteCliente = null;
      });
      return;
    }

    final creditoPendiente = await _ventaRepository
        .obtenerCreditoPendienteCliente(cliente!.id!);

    if (!mounted) {
      return;
    }

    setState(() {
      _creditoPendienteCliente = creditoPendiente;
    });
  }

  void _agregarProductoAVenta(ProductoModel producto, int cantidad) {
    if (cantidad <= 0) {
      _mostrarMensaje('La cantidad debe ser mayor a 0');
      return;
    }

    final index = _ventaTemporal.indexWhere(
      (item) => item.producto.id == producto.id,
    );
    final cantidadActual = index == -1 ? 0 : _ventaTemporal[index].cantidad;
    final nuevaCantidad = cantidadActual + cantidad;

    if (_inventarioControlado && nuevaCantidad > _stockDisponible(producto)) {
      _mostrarMensaje('No hay stock suficiente para agregar esa cantidad');
      return;
    }

    setState(() {
      if (index == -1) {
        _ventaTemporal.add(
          _VentaTemporalItem(producto: producto, cantidad: cantidad),
        );
      } else {
        _ventaTemporal[index] = _ventaTemporal[index].copyWith(
          cantidad: nuevaCantidad,
        );
      }
    });
  }

  Future<void> _abrirEdicionVentaTemporal(_VentaTemporalItem item) async {
    final resultado = await showModalBottomSheet<_EditarVentaTemporalResult>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _EditarVentaTemporalSheet(
          item: item,
          modoInventario: _modoInventario,
          stockDisponible: _stockDisponible(item.producto),
        );
      },
    );

    if (resultado == null) {
      return;
    }

    final index = _ventaTemporal.indexWhere(
      (ventaItem) => ventaItem.producto.id == item.producto.id,
    );

    if (index == -1) {
      return;
    }

    setState(() {
      if (resultado.eliminar) {
        _ventaTemporal.removeAt(index);
      } else {
        _ventaTemporal[index] = _ventaTemporal[index].copyWith(
          cantidad: resultado.cantidad,
        );
      }
    });
  }

  Future<void> _finalizarVenta() async {
    if (_ventaTemporal.isEmpty) {
      _mostrarMensaje('Agrega al menos un producto a la venta');
      return;
    }

    setState(() {
      _finalizando = true;
    });

    try {
      final cliente = _clienteSeleccionado;
      var creditoAnterior = 0.0;
      var creditoResultante = 0.0;
      var limiteCreditoCliente = 0.0;

      if (_metodoPago == 'credito') {
        if (cliente?.id == null || !_clientePermiteCredito(cliente)) {
          _mostrarMensaje('El pago a credito requiere un cliente con credito.');
          return;
        }

        creditoAnterior = await _ventaRepository.obtenerCreditoPendienteCliente(
          cliente!.id!,
        );
        creditoResultante = creditoAnterior + _totalGeneral;
        limiteCreditoCliente = cliente.limiteCredito;

        if (creditoResultante > limiteCreditoCliente) {
          _mostrarMensaje('La venta supera el limite de credito del cliente.');
          return;
        }
      }

      final rutaActiva = await _rutaRepository.obtenerRutaActiva();

      if (rutaActiva?.id == null) {
        if (mounted) {
          _mostrarMensaje('Debes iniciar una ruta antes de registrar ventas.');
        }

        return;
      }

      final venta = VentaModel(
        fecha: DateTime.now().toIso8601String(),
        total: _totalGeneral,
        metodoPago: _metodoPago,
        estado: _metodoPago == 'credito' ? 'pendiente_credito' : 'pagada',
        rutaId: rutaActiva!.id,
        clienteId: cliente?.id,
        clienteNombre: cliente?.nombre ?? 'Publico general',
        creditoAnterior: creditoAnterior,
        creditoResultante: creditoResultante,
        limiteCreditoCliente: limiteCreditoCliente,
      );

      final detalles = _ventaTemporal.map((item) {
        final producto = item.producto;

        return DetalleVentaModel(
          ventaId: 0,
          productoId: producto.id!,
          nombreProducto: producto.nombre,
          cantidad: item.cantidad,
          precioUnitario: producto.precio,
          subtotal: item.subtotal,
        );
      }).toList();

      final ventaId = await _ventaRepository.registrarVenta(
        venta: venta,
        detalles: detalles,
        modoInventario: _modoInventario,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _ventaTemporal.clear();
      });

      await _buscarProductos(_busquedaController.text);

      if (!mounted) {
        return;
      }

      setState(() {
        _finalizando = false;
      });

      Navigator.of(context).pushNamed(AppRoutes.ticket, arguments: ventaId);
    } catch (error) {
      if (!mounted) {
        return;
      }

      _mostrarMensaje('No se pudo guardar la venta: $error');
    } finally {
      if (mounted) {
        setState(() {
          _finalizando = false;
        });
      }
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(mensaje)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Punto de venta')),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      '\$${_totalGeneral.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(_mensajeModoInventario),
                  ],
                ),
              ),
              FilledButton(
                onPressed: _finalizando ? null : _finalizarVenta,
                child: Text(
                  _finalizando ? 'Finalizando...' : 'Finalizar venta',
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _busquedaController,
              decoration: const InputDecoration(
                labelText: 'Buscar producto',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: _buscarProductos,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Cliente',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(_clienteSeleccionado?.nombre ?? 'Publico general'),
                    if (_clienteSeleccionado?.ubicacion != null)
                      Text('Ubicacion: ${_clienteSeleccionado!.ubicacion}'),
                    if (_clientePermiteCredito(_clienteSeleccionado) &&
                        _creditoPendienteCliente != null)
                      Text(
                        'Credito disponible: \$${(_clienteSeleccionado!.limiteCredito - _creditoPendienteCliente!).toStringAsFixed(2)}',
                      ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: _abrirSeleccionCliente,
                            child: const Text('Seleccionar cliente'),
                          ),
                        ),
                        if (_clienteSeleccionado != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: _limpiarCliente,
                            icon: const Icon(Icons.clear),
                            tooltip: 'Publico general',
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _metodoPago,
                      decoration: const InputDecoration(
                        labelText: 'Metodo de pago',
                        border: OutlineInputBorder(),
                      ),
                      items: _metodosPagoDisponibles.map((metodo) {
                        return DropdownMenuItem(
                          value: metodo,
                          child: Text(metodo),
                        );
                      }).toList(),
                      onChanged: (metodo) {
                        if (metodo == null) {
                          return;
                        }

                        setState(() {
                          _metodoPago = metodo;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (_buscando)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_resultados.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('No se encontraron productos')),
              )
            else
              ..._resultados.map(
                (producto) => Card(
                  child: ListTile(
                    title: Text(producto.nombre),
                    subtitle: Text(
                      'Codigo: ${producto.codigo ?? '-'} | '
                      '${_inventarioControlado ? 'Stock: ${_stockDisponible(producto)}' : _mensajeModoInventario}',
                    ),
                    trailing: Text('\$${producto.precio.toStringAsFixed(2)}'),
                    onTap: () => _abrirCapturaCantidad(producto),
                  ),
                ),
              ),
            const SizedBox(height: 24),
            Text(
              'Venta temporal',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_ventaTemporal.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Center(child: Text('No hay productos en la venta')),
              )
            else
              ..._ventaTemporal.map(
                (item) => Card(
                  child: ListTile(
                    title: Text(item.producto.nombre),
                    subtitle: Text(
                      'Cantidad: ${item.cantidad} | P. unitario: \$${item.producto.precio.toStringAsFixed(2)}',
                    ),
                    trailing: Text('\$${item.subtotal.toStringAsFixed(2)}'),
                    onTap: () => _abrirEdicionVentaTemporal(item),
                  ),
                ),
              ),
            const SizedBox(height: 96),
          ],
        ),
      ),
    );
  }
}

class _CantidadProductoSheet extends StatefulWidget {
  const _CantidadProductoSheet({
    required this.producto,
    required this.cantidadEnVenta,
    required this.modoInventario,
    required this.stockDisponible,
  });

  final ProductoModel producto;
  final int cantidadEnVenta;
  final String modoInventario;
  final int stockDisponible;

  @override
  State<_CantidadProductoSheet> createState() => _CantidadProductoSheetState();
}

class _CantidadProductoSheetState extends State<_CantidadProductoSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cantidadController;

  int get _disponibleParaAgregar {
    return widget.stockDisponible - widget.cantidadEnVenta;
  }

  bool get _inventarioControlado {
    return widget.modoInventario ==
        ConfiguracionSistemaRepository.modoControlado;
  }

  String get _mensajeModoInventario {
    return 'Inventario desactivado';
  }

  @override
  void initState() {
    super.initState();
    _cantidadController = TextEditingController(
      text: _inventarioControlado && _disponibleParaAgregar <= 0 ? '0' : '1',
    );
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    super.dispose();
  }

  void _sumar() {
    final cantidad = int.tryParse(_cantidadController.text) ?? 0;

    if (!_inventarioControlado || cantidad < _disponibleParaAgregar) {
      setState(() {
        _cantidadController.text = (cantidad + 1).toString();
      });
    }
  }

  void _restar() {
    final cantidad = int.tryParse(_cantidadController.text) ?? 0;

    if (cantidad > 1) {
      setState(() {
        _cantidadController.text = (cantidad - 1).toString();
      });
    }
  }

  void _agregar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.of(context).pop(int.parse(_cantidadController.text));
  }

  String? _validarCantidad(String? value) {
    final cantidad = int.tryParse(value ?? '');

    if (cantidad == null || cantidad <= 0) {
      return 'La cantidad debe ser mayor a 0';
    }

    if (_inventarioControlado && cantidad > _disponibleParaAgregar) {
      return 'Solo puedes agregar $_disponibleParaAgregar mas';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final producto = widget.producto;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                producto.nombre,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (producto.codigo != null && producto.codigo!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('Codigo: ${producto.codigo}'),
              ],
              const SizedBox(height: 8),
              Text('Precio: \$${producto.precio.toStringAsFixed(2)}'),
              if (_inventarioControlado) ...[
                Text('Stock disponible: ${widget.stockDisponible}'),
                Text('Ya agregado: ${widget.cantidadEnVenta}'),
                Text('Disponible para agregar: $_disponibleParaAgregar'),
              ] else
                Text(_mensajeModoInventario),
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: _restar,
                    icon: const Icon(Icons.remove),
                    tooltip: 'Restar cantidad',
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _cantidadController,
                      decoration: const InputDecoration(
                        labelText: 'Cantidad a agregar',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: _validarCantidad,
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    onPressed: _sumar,
                    icon: const Icon(Icons.add),
                    tooltip: 'Sumar cantidad',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _inventarioControlado && _disponibleParaAgregar <= 0
                    ? null
                    : _agregar,
                child: const Text('Agregar a venta'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SeleccionClienteSheet extends StatefulWidget {
  const _SeleccionClienteSheet({required this.repository});

  final ClienteRepository repository;

  @override
  State<_SeleccionClienteSheet> createState() => _SeleccionClienteSheetState();
}

class _SeleccionClienteSheetState extends State<_SeleccionClienteSheet> {
  final _busquedaController = TextEditingController();
  List<ClienteModel> _clientes = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _buscarClientes();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  Future<void> _buscarClientes() async {
    setState(() {
      _cargando = true;
    });

    final clientes = await widget.repository.buscarClientes(
      _busquedaController.text,
      estado: 'activos',
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _clientes = clientes;
      _cargando = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Seleccionar cliente',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _busquedaController,
              decoration: const InputDecoration(
                labelText: 'Buscar por nombre, RFC o ubicacion',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => _buscarClientes(),
            ),
            const SizedBox(height: 12),
            if (_cargando)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_clientes.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: Text('No hay clientes activos')),
              )
            else
              ..._clientes.map(
                (cliente) => Card(
                  child: ListTile(
                    title: Text(cliente.nombre),
                    subtitle: Text(
                      'RFC: ${cliente.rfc ?? '-'} | '
                      'Credito: ${cliente.tieneCredito == 1 ? 'Si' : 'No'}',
                    ),
                    onTap: () => Navigator.of(context).pop(cliente),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EditarVentaTemporalSheet extends StatefulWidget {
  const _EditarVentaTemporalSheet({
    required this.item,
    required this.modoInventario,
    required this.stockDisponible,
  });

  final _VentaTemporalItem item;
  final String modoInventario;
  final int stockDisponible;

  @override
  State<_EditarVentaTemporalSheet> createState() =>
      _EditarVentaTemporalSheetState();
}

class _EditarVentaTemporalSheetState extends State<_EditarVentaTemporalSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _cantidadController;

  ProductoModel get _producto => widget.item.producto;

  bool get _inventarioControlado {
    return widget.modoInventario ==
        ConfiguracionSistemaRepository.modoControlado;
  }

  String get _mensajeModoInventario {
    return 'Inventario desactivado';
  }

  double get _subtotal {
    final cantidad = int.tryParse(_cantidadController.text) ?? 0;

    return cantidad * _producto.precio;
  }

  @override
  void initState() {
    super.initState();
    _cantidadController = TextEditingController(
      text: widget.item.cantidad.toString(),
    );
  }

  @override
  void dispose() {
    _cantidadController.dispose();
    super.dispose();
  }

  void _sumar() {
    final cantidad = int.tryParse(_cantidadController.text) ?? 0;

    if (!_inventarioControlado || cantidad < widget.stockDisponible) {
      setState(() {
        _cantidadController.text = (cantidad + 1).toString();
      });
    }
  }

  void _restar() {
    final cantidad = int.tryParse(_cantidadController.text) ?? 0;

    if (cantidad > 1) {
      setState(() {
        _cantidadController.text = (cantidad - 1).toString();
      });
    }
  }

  void _actualizar() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.of(context).pop(
      _EditarVentaTemporalResult(cantidad: int.parse(_cantidadController.text)),
    );
  }

  void _eliminar() {
    Navigator.of(context).pop(const _EditarVentaTemporalResult(eliminar: true));
  }

  String? _validarCantidad(String? value) {
    final cantidad = int.tryParse(value ?? '');

    if (cantidad == null || cantidad <= 0) {
      return 'La cantidad debe ser mayor a 0. Para quitarlo usa Eliminar de venta.';
    }

    if (_inventarioControlado && cantidad > widget.stockDisponible) {
      return 'La cantidad no debe superar el stock disponible.';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _producto.nombre,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (_producto.codigo != null && _producto.codigo!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text('Codigo: ${_producto.codigo}'),
              ],
              const SizedBox(height: 8),
              Text('Precio unitario: \$${_producto.precio.toStringAsFixed(2)}'),
              if (_inventarioControlado)
                Text('Stock disponible: ${widget.stockDisponible}')
              else
                Text(_mensajeModoInventario),
              Text('Cantidad actual: ${widget.item.cantidad}'),
              Text(
                'Subtotal actual: \$${widget.item.subtotal.toStringAsFixed(2)}',
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  IconButton.filledTonal(
                    onPressed: _restar,
                    icon: const Icon(Icons.remove),
                    tooltip: 'Restar cantidad',
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _cantidadController,
                      decoration: const InputDecoration(
                        labelText: 'Nueva cantidad',
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: _validarCantidad,
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 12),
                  IconButton.filledTonal(
                    onPressed: _sumar,
                    icon: const Icon(Icons.add),
                    tooltip: 'Sumar cantidad',
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text('Nuevo subtotal: \$${_subtotal.toStringAsFixed(2)}'),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _actualizar,
                child: const Text('Actualizar cantidad'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _eliminar,
                child: const Text('Eliminar de venta'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditarVentaTemporalResult {
  const _EditarVentaTemporalResult({this.cantidad = 0, this.eliminar = false});

  final int cantidad;
  final bool eliminar;
}

class _VentaTemporalItem {
  const _VentaTemporalItem({required this.producto, required this.cantidad});

  final ProductoModel producto;
  final int cantidad;

  double get subtotal => producto.precio * cantidad;

  _VentaTemporalItem copyWith({int? cantidad}) {
    return _VentaTemporalItem(
      producto: producto,
      cantidad: cantidad ?? this.cantidad,
    );
  }
}
