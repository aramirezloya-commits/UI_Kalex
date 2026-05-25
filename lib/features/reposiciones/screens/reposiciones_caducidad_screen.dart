import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/models/cliente_model.dart';
import 'package:kalex_ruta/data/models/detalle_reposicion_caducidad_model.dart';
import 'package:kalex_ruta/data/models/producto_model.dart';
import 'package:kalex_ruta/data/models/reposicion_caducidad_model.dart';
import 'package:kalex_ruta/data/repositories/cliente_repository.dart';
import 'package:kalex_ruta/data/repositories/configuracion_sistema_repository.dart';
import 'package:kalex_ruta/data/repositories/producto_repository.dart';
import 'package:kalex_ruta/data/repositories/reposicion_caducidad_repository.dart';
import 'package:kalex_ruta/data/repositories/ruta_repository.dart';

class ReposicionesCaducidadScreen extends StatefulWidget {
  const ReposicionesCaducidadScreen({super.key});

  @override
  State<ReposicionesCaducidadScreen> createState() =>
      _ReposicionesCaducidadScreenState();
}

class _ReposicionesCaducidadScreenState
    extends State<ReposicionesCaducidadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _clienteRepository = ClienteRepository();
  final _configuracionSistemaRepository = ConfiguracionSistemaRepository();
  final _productoRepository = ProductoRepository();
  final _reposicionRepository = ReposicionCaducidadRepository();
  final _rutaRepository = RutaRepository();
  final _busquedaCaducadoController = TextEditingController();
  final _articuloCaducadoIdController = TextEditingController();
  final _cantidadCaducadaController = TextEditingController();
  final _motivoController = TextEditingController();
  final _busquedaEntregadoController = TextEditingController();
  final _articuloEntregadoIdController = TextEditingController();
  final _cantidadEntregadaController = TextEditingController();

  final List<_ReposicionTemporalItem> _reposicionesTemporales = [];
  List<ProductoModel> _resultadosCaducado = [];
  List<ProductoModel> _resultadosEntregado = [];
  ClienteModel? _clienteSeleccionado;
  ProductoModel? _articuloCaducadoSeleccionado;
  ProductoModel? _articuloEntregadoSeleccionado;
  bool _agregando = false;
  bool _registrando = false;
  bool _buscandoCaducado = false;
  bool _buscandoEntregado = false;

  @override
  void initState() {
    super.initState();
    _cantidadCaducadaController.text = '1';
    _cantidadEntregadaController.text = '1';
  }

  @override
  void dispose() {
    _busquedaCaducadoController.dispose();
    _articuloCaducadoIdController.dispose();
    _cantidadCaducadaController.dispose();
    _motivoController.dispose();
    _busquedaEntregadoController.dispose();
    _articuloEntregadoIdController.dispose();
    _cantidadEntregadaController.dispose();
    super.dispose();
  }

  Future<void> _buscarArticulosCaducados(String termino) async {
    if (termino.trim().isEmpty) {
      setState(() {
        _resultadosCaducado = [];
        _buscandoCaducado = false;
      });
      return;
    }

    setState(() {
      _buscandoCaducado = true;
    });

    final productos = await _productoRepository.buscarProductosPorEstado(
      termino,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _resultadosCaducado = productos;
      _buscandoCaducado = false;
    });
  }

  Future<void> _buscarArticulosEntregados(String termino) async {
    if (termino.trim().isEmpty) {
      setState(() {
        _resultadosEntregado = [];
        _buscandoEntregado = false;
      });
      return;
    }

    setState(() {
      _buscandoEntregado = true;
    });

    final productos = await _productoRepository.buscarProductos(termino);

    if (!mounted) {
      return;
    }

    setState(() {
      _resultadosEntregado = productos;
      _buscandoEntregado = false;
    });
  }

  void _seleccionarArticuloCaducado(ProductoModel producto) {
    final codigo = producto.codigo;

    if (codigo == null || codigo.trim().isEmpty) {
      _mostrarMensaje('El articulo seleccionado no tiene ID registrado.');
      return;
    }

    setState(() {
      _articuloCaducadoSeleccionado = producto;
      _articuloCaducadoIdController.text = codigo;
      _busquedaCaducadoController.text = producto.nombre;
      _resultadosCaducado = [];
    });
  }

  void _seleccionarArticuloEntregado(ProductoModel producto) {
    final codigo = producto.codigo;

    if (codigo == null || codigo.trim().isEmpty) {
      _mostrarMensaje('El articulo seleccionado no tiene ID registrado.');
      return;
    }

    setState(() {
      _articuloEntregadoSeleccionado = producto;
      _articuloEntregadoIdController.text = codigo;
      _busquedaEntregadoController.text = producto.nombre;
      _resultadosEntregado = [];
    });
  }

  void _actualizarIdCaducado(String value) {
    final seleccionado = _articuloCaducadoSeleccionado;

    if (seleccionado != null && value.trim() != seleccionado.codigo) {
      setState(() {
        _articuloCaducadoSeleccionado = null;
      });
    }
  }

  void _actualizarIdEntregado(String value) {
    final seleccionado = _articuloEntregadoSeleccionado;

    if (seleccionado != null && value.trim() != seleccionado.codigo) {
      setState(() {
        _articuloEntregadoSeleccionado = null;
      });
    }
  }

  Future<void> _abrirSeleccionCliente() async {
    final cliente = await showModalBottomSheet<ClienteModel>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _SeleccionClienteReposicionSheet(
          repository: _clienteRepository,
        );
      },
    );

    if (cliente == null) {
      return;
    }

    setState(() {
      _clienteSeleccionado = cliente;
    });
  }

  void _limpiarCliente() {
    setState(() {
      _clienteSeleccionado = null;
    });
  }

  Future<void> _agregarReposicionTemporal() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _agregando = true;
    });

    try {
      final articuloCaducadoId = _articuloCaducadoIdController.text.trim();
      final cantidadCaducada = int.parse(_cantidadCaducadaController.text);
      final articuloEntregadoId =
          _articuloEntregadoIdController.text.trim();
      final cantidadEntregada = int.parse(_cantidadEntregadaController.text);
      final articuloCaducado =
          await _productoRepository.obtenerProductoPorCodigo(
        articuloCaducadoId,
        soloActivos: false,
      );
      final articuloEntregado =
          await _productoRepository.obtenerProductoPorCodigo(
        articuloEntregadoId,
      );

      if (articuloCaducado == null) {
        _mostrarMensaje('El articulo caducado no existe.');
        return;
      }

      if (articuloEntregado == null || articuloEntregado.activo != 1) {
        _mostrarMensaje('El articulo entregado no existe o no esta activo.');
        return;
      }

      setState(() {
        _reposicionesTemporales.add(
          _ReposicionTemporalItem(
            articuloCaducado: articuloCaducado,
            cantidadCaducada: cantidadCaducada,
            motivo: _motivoController.text.trim(),
            articuloEntregado: articuloEntregado,
            cantidadEntregada: cantidadEntregada,
          ),
        );
      });

      _articuloCaducadoIdController.clear();
      _articuloCaducadoSeleccionado = null;
      _busquedaCaducadoController.clear();
      _resultadosCaducado = [];
      _cantidadCaducadaController.text = '1';
      _motivoController.clear();
      _articuloEntregadoIdController.clear();
      _articuloEntregadoSeleccionado = null;
      _busquedaEntregadoController.clear();
      _resultadosEntregado = [];
      _cantidadEntregadaController.text = '1';
      _mostrarMensaje('Producto agregado a la reposicion.');
    } catch (error) {
      _mostrarMensaje('No se pudo agregar: $error');
    } finally {
      if (mounted) {
        setState(() {
          _agregando = false;
        });
      }
    }
  }

  Future<void> _registrarReposicion() async {
    if (_reposicionesTemporales.isEmpty) {
      _mostrarMensaje('Agrega al menos un producto a la tabla temporal.');
      return;
    }

    setState(() {
      _registrando = true;
    });

    try {
      final rutaActiva = await _rutaRepository.obtenerRutaActiva();
      final modoInventario = await _configuracionSistemaRepository
          .obtenerModoInventario();

      if (rutaActiva?.id == null) {
        _mostrarMensaje('Debes iniciar una ruta antes de registrar reposiciones.');
        return;
      }

      final reposicion = ReposicionCaducidadModel(
        fecha: DateTime.now().toIso8601String(),
        rutaId: rutaActiva!.id,
        clienteId: _clienteSeleccionado?.id,
        clienteNombre: _clienteSeleccionado?.nombre ?? 'Publico general',
      );

      final detalles = _reposicionesTemporales.map((item) {
        return DetalleReposicionCaducidadModel(
          reposicionId: 0,
          articuloCaducadoId: item.articuloCaducado.codigo!,
          nombreArticuloCaducado: item.articuloCaducado.nombre,
          cantidadCaducada: item.cantidadCaducada,
          motivo: item.motivo,
          articuloEntregadoId: item.articuloEntregado.codigo!,
          nombreArticuloEntregado: item.articuloEntregado.nombre,
          cantidadEntregada: item.cantidadEntregada,
        );
      }).toList();

      await _reposicionRepository.registrarReposicion(
        reposicion: reposicion,
        detalles: detalles,
        modoInventario: modoInventario,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _reposicionesTemporales.clear();
      });

      _mostrarMensaje('Reposicion registrada correctamente.');
    } catch (error) {
      _mostrarMensaje('No se pudo registrar la reposicion: $error');
    } finally {
      if (mounted) {
        setState(() {
          _registrando = false;
        });
      }
    }
  }

  void _quitarReposicionTemporal(int index) {
    setState(() {
      _reposicionesTemporales.removeAt(index);
    });
  }

  String? _validarEnteroPositivo(String? value) {
    final numero = int.tryParse(value ?? '');

    if (numero == null || numero <= 0) {
      return 'Ingresa un numero mayor a 0';
    }

    return null;
  }

  String? _validarIdArticulo(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingresa el ID del articulo';
    }

    return null;
  }

  void _mostrarMensaje(String mensaje) {
    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reposiciones por caducidad'),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            border: Border(
              top: BorderSide(color: Theme.of(context).dividerColor),
            ),
          ),
          child: FilledButton.icon(
            onPressed: _registrando ? null : _registrarReposicion,
            icon: const Icon(Icons.inventory_2_outlined),
            label: Text(
              _registrando ? 'Registrando...' : 'Registrar reposicion',
            ),
          ),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Form(
              key: _formKey,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Captura',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      Card(
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'Cliente',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _clienteSeleccionado?.nombre ??
                                    'Publico general',
                              ),
                              if (_clienteSeleccionado?.ubicacion != null)
                                Text(
                                  'Ubicacion: ${_clienteSeleccionado!.ubicacion}',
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
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _busquedaCaducadoController,
                        decoration: const InputDecoration(
                          labelText: 'Buscar articulo caducado',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.search),
                        ),
                        textCapitalization: TextCapitalization.none,
                        onChanged: _buscarArticulosCaducados,
                      ),
                      _ResultadosArticulosList(
                        cargando: _buscandoCaducado,
                        productos: _resultadosCaducado,
                        onSeleccionar: _seleccionarArticuloCaducado,
                      ),
                      if (_articuloCaducadoSeleccionado != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Seleccionado: ${_articuloCaducadoSeleccionado!.nombre}',
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _articuloCaducadoIdController,
                        decoration: const InputDecoration(
                          labelText: 'ID del articulo caducado',
                          border: OutlineInputBorder(),
                        ),
                        textCapitalization: TextCapitalization.none,
                        onChanged: _actualizarIdCaducado,
                        validator: _validarIdArticulo,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _cantidadCaducadaController,
                        decoration: const InputDecoration(
                          labelText: 'Cantidad reportada',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: _validarEnteroPositivo,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _motivoController,
                        decoration: const InputDecoration(
                          labelText: 'Motivo u observacion',
                          border: OutlineInputBorder(),
                        ),
                        minLines: 2,
                        maxLines: 4,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _busquedaEntregadoController,
                        decoration: const InputDecoration(
                          labelText: 'Buscar articulo entregado',
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.search),
                        ),
                        textCapitalization: TextCapitalization.none,
                        onChanged: _buscarArticulosEntregados,
                      ),
                      _ResultadosArticulosList(
                        cargando: _buscandoEntregado,
                        productos: _resultadosEntregado,
                        onSeleccionar: _seleccionarArticuloEntregado,
                      ),
                      if (_articuloEntregadoSeleccionado != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          'Seleccionado: ${_articuloEntregadoSeleccionado!.nombre}',
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _articuloEntregadoIdController,
                        decoration: const InputDecoration(
                          labelText: 'ID del articulo entregado',
                          border: OutlineInputBorder(),
                        ),
                        textCapitalization: TextCapitalization.none,
                        onChanged: _actualizarIdEntregado,
                        validator: _validarIdArticulo,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _cantidadEntregadaController,
                        decoration: const InputDecoration(
                          labelText: 'Cantidad entregada',
                          border: OutlineInputBorder(),
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        validator: _validarEnteroPositivo,
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed:
                            _agregando ? null : _agregarReposicionTemporal,
                        icon: const Icon(Icons.add),
                        label: Text(
                          _agregando ? 'Agregando...' : 'Agregar a tabla',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Tabla temporal',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (_reposicionesTemporales.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No hay productos agregados'),
                ),
              )
            else
              ..._reposicionesTemporales.indexed.map(
                (entry) {
                  final index = entry.$1;
                  final item = entry.$2;

                  return Card(
                    child: ListTile(
                      title: Text(
                        '${item.articuloCaducado.codigo ?? '-'} - '
                        '${item.articuloCaducado.nombre}',
                      ),
                      subtitle: Text(
                        'Reportado: ${item.cantidadCaducada}\n'
                        'Entregado: ${item.articuloEntregado.codigo ?? '-'} - '
                        '${item.articuloEntregado.nombre} '
                        '(${item.cantidadEntregada})\n'
                        'Motivo: ${item.motivo.isEmpty ? '-' : item.motivo}',
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        onPressed: () => _quitarReposicionTemporal(index),
                        icon: const Icon(Icons.delete_outline),
                        tooltip: 'Quitar',
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 96),
          ],
        ),
      ),
    );
  }
}

class _ResultadosArticulosList extends StatelessWidget {
  const _ResultadosArticulosList({
    required this.cargando,
    required this.productos,
    required this.onSeleccionar,
  });

  final bool cargando;
  final List<ProductoModel> productos;
  final ValueChanged<ProductoModel> onSeleccionar;

  @override
  Widget build(BuildContext context) {
    if (cargando) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: LinearProgressIndicator(),
      );
    }

    if (productos.isEmpty) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 220),
        child: ListView.builder(
          shrinkWrap: true,
          itemCount: productos.length,
          itemBuilder: (context, index) {
            final producto = productos[index];

            return Card(
              child: ListTile(
                dense: true,
                title: Text(producto.nombre),
                subtitle: Text(
                  'ID: ${producto.codigo ?? '-'} | Stock: ${producto.stock}',
                ),
                onTap: () => onSeleccionar(producto),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SeleccionClienteReposicionSheet extends StatefulWidget {
  const _SeleccionClienteReposicionSheet({
    required this.repository,
  });

  final ClienteRepository repository;

  @override
  State<_SeleccionClienteReposicionSheet> createState() =>
      _SeleccionClienteReposicionSheetState();
}

class _SeleccionClienteReposicionSheetState
    extends State<_SeleccionClienteReposicionSheet> {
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
                child: Center(
                  child: Text('No hay clientes activos'),
                ),
              )
            else
              ..._clientes.map(
                (cliente) => Card(
                  child: ListTile(
                    title: Text(cliente.nombre),
                    subtitle: Text(
                      'RFC: ${cliente.rfc ?? '-'} | '
                      'Ubicacion: ${cliente.ubicacion ?? '-'}',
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

class _ReposicionTemporalItem {
  const _ReposicionTemporalItem({
    required this.articuloCaducado,
    required this.cantidadCaducada,
    required this.motivo,
    required this.articuloEntregado,
    required this.cantidadEntregada,
  });

  final ProductoModel articuloCaducado;
  final int cantidadCaducada;
  final String motivo;
  final ProductoModel articuloEntregado;
  final int cantidadEntregada;
}
