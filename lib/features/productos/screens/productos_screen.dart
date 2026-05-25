import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/models/producto_model.dart';
import 'package:kalex_ruta/data/repositories/producto_repository.dart';

enum _FiltroEstadoProducto {
  activos,
  inactivos,
  todos,
}

class ProductosScreen extends StatefulWidget {
  const ProductosScreen({super.key});

  @override
  State<ProductosScreen> createState() => _ProductosScreenState();
}

class _ProductosScreenState extends State<ProductosScreen> {
  final _repository = ProductoRepository();
  final _busquedaController = TextEditingController();

  List<ProductoModel> _productos = [];
  _FiltroEstadoProducto _filtroEstado = _FiltroEstadoProducto.activos;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarProductos();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  int? get _activoFiltro {
    switch (_filtroEstado) {
      case _FiltroEstadoProducto.activos:
        return 1;
      case _FiltroEstadoProducto.inactivos:
        return 0;
      case _FiltroEstadoProducto.todos:
        return null;
    }
  }

  Future<void> _cargarProductos() async {
    setState(() {
      _cargando = true;
    });

    final productos = await _repository.buscarProductosPorEstado(
      _busquedaController.text,
      activo: _activoFiltro,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _productos = productos;
      _cargando = false;
    });
  }

  Future<void> _abrirFormularioProducto([ProductoModel? producto]) async {
    final guardado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _ProductoFormSheet(
          producto: producto,
          repository: _repository,
        );
      },
    );

    if (guardado == true) {
      await _cargarProductos();
    }
  }

  Future<void> _confirmarDesactivar(ProductoModel producto) async {
    final id = producto.id;

    if (id == null) {
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Desactivar producto'),
          content: Text('Quieres desactivar "${producto.nombre}"?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Desactivar'),
            ),
          ],
        );
      },
    );

    if (confirmar == true) {
      await _repository.desactivarProducto(id);
      await _cargarProductos();
    }
  }

  Future<void> _reactivarProducto(ProductoModel producto) async {
    final id = producto.id;

    if (id == null) {
      return;
    }

    await _repository.reactivarProducto(id);
    await _cargarProductos();
  }

  void _cambiarFiltro(_FiltroEstadoProducto filtro) {
    setState(() {
      _filtroEstado = filtro;
    });

    _cargarProductos();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Productos',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _abrirFormularioProducto(),
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar producto'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _busquedaController,
              decoration: const InputDecoration(
                labelText: 'Buscar por ID, codigo o nombre',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => _cargarProductos(),
            ),
            const SizedBox(height: 12),
            SegmentedButton<_FiltroEstadoProducto>(
              segments: const [
                ButtonSegment(
                  value: _FiltroEstadoProducto.activos,
                  label: Text('Activos'),
                ),
                ButtonSegment(
                  value: _FiltroEstadoProducto.inactivos,
                  label: Text('Inactivos'),
                ),
                ButtonSegment(
                  value: _FiltroEstadoProducto.todos,
                  label: Text('Todos'),
                ),
              ],
              selected: {_filtroEstado},
              onSelectionChanged: (selected) {
                _cambiarFiltro(selected.first);
              },
            ),
            const SizedBox(height: 16),
            if (_cargando)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_productos.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No hay productos para mostrar'),
                ),
              )
            else
              ..._productos.map(
                (producto) => _ProductoListItem(
                  producto: producto,
                  onEditar: () => _abrirFormularioProducto(producto),
                  onDesactivar: () => _confirmarDesactivar(producto),
                  onReactivar: () => _reactivarProducto(producto),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductoListItem extends StatelessWidget {
  const _ProductoListItem({
    required this.producto,
    required this.onEditar,
    required this.onDesactivar,
    required this.onReactivar,
  });

  final ProductoModel producto;
  final VoidCallback onEditar;
  final VoidCallback onDesactivar;
  final VoidCallback onReactivar;

  @override
  Widget build(BuildContext context) {
    final activo = producto.activo == 1;

    return Card(
      child: ListTile(
        title: Text('${producto.id ?? '-'} - ${producto.nombre}'),
        subtitle: Text(
          'Codigo: ${producto.codigo ?? '-'}\n'
          'Precio: \$${producto.precio.toStringAsFixed(2)} | '
          'Estado: ${activo ? 'Activo' : 'Inactivo'}',
        ),
        isThreeLine: true,
        trailing: Wrap(
          spacing: 4,
          children: [
            IconButton(
              onPressed: onEditar,
              icon: const Icon(Icons.edit),
              tooltip: 'Editar',
            ),
            if (activo)
              IconButton(
                onPressed: onDesactivar,
                icon: const Icon(Icons.delete_outline),
                tooltip: 'Desactivar',
              )
            else
              TextButton(
                onPressed: onReactivar,
                child: const Text('Reactivar'),
              ),
          ],
        ),
      ),
    );
  }
}

class _ProductoFormSheet extends StatefulWidget {
  const _ProductoFormSheet({
    required this.repository,
    this.producto,
  });

  final ProductoRepository repository;
  final ProductoModel? producto;

  @override
  State<_ProductoFormSheet> createState() => _ProductoFormSheetState();
}

class _ProductoFormSheetState extends State<_ProductoFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codigoController;
  late final TextEditingController _nombreController;
  late final TextEditingController _precioController;
  bool _guardando = false;

  bool get _editando => widget.producto != null;

  @override
  void initState() {
    super.initState();
    final producto = widget.producto;
    _codigoController = TextEditingController(text: producto?.codigo ?? '');
    _nombreController = TextEditingController(text: producto?.nombre ?? '');
    _precioController = TextEditingController(
      text: producto == null ? '' : producto.precio.toString(),
    );
  }

  @override
  void dispose() {
    _codigoController.dispose();
    _nombreController.dispose();
    _precioController.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _guardando = true;
    });

    try {
      final codigo = _codigoController.text.trim();
      final codigoDuplicado = await widget.repository.existeCodigoProducto(
        codigo,
        excluirId: widget.producto?.id,
      );

      if (codigoDuplicado) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Ya existe un producto con este código.'),
            ),
          );
        }

        return;
      }

      final producto = ProductoModel(
        id: widget.producto?.id,
        codigo: codigo.isEmpty ? null : codigo,
        nombre: _nombreController.text.trim(),
        precio: double.parse(_precioController.text),
        stock: widget.producto?.stock ?? 0,
        activo: widget.producto?.activo ?? 1,
      );

      if (_editando) {
        await widget.repository.actualizarProducto(producto);
      } else {
        await widget.repository.insertarProducto(producto);
      }

      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _guardando = false;
        });
      }
    }
  }

  String? _validarNombre(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Ingresa el nombre del producto';
    }

    return null;
  }

  String? _validarPrecio(String? value) {
    final precio = double.tryParse(value ?? '');

    if (precio == null || precio <= 0) {
      return 'Ingresa un precio mayor a 0';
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
                _editando ? 'Editar producto' : 'Agregar producto',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _codigoController,
                decoration: const InputDecoration(
                  labelText: 'Codigo',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _nombreController,
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  border: OutlineInputBorder(),
                ),
                validator: _validarNombre,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _precioController,
                decoration: const InputDecoration(
                  labelText: 'Precio',
                  border: OutlineInputBorder(),
                ),
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                validator: _validarPrecio,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _guardando ? null : _guardar,
                child: Text(
                  _guardando
                      ? 'Guardando...'
                      : _editando
                          ? 'Actualizar producto'
                          : 'Guardar producto',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: _guardando ? null : () => Navigator.of(context).pop(),
                child: const Text('Cancelar'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
