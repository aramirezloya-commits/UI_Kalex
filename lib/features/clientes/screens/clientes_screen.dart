import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kalex_ruta/data/models/cliente_model.dart';
import 'package:kalex_ruta/data/repositories/cliente_repository.dart';

enum _FiltroEstadoCliente {
  activos,
  inactivos,
  todos,
}

class ClientesScreen extends StatefulWidget {
  const ClientesScreen({super.key});

  @override
  State<ClientesScreen> createState() => _ClientesScreenState();
}

class _ClientesScreenState extends State<ClientesScreen> {
  final _repository = ClienteRepository();
  final _busquedaController = TextEditingController();

  List<ClienteModel> _clientes = [];
  _FiltroEstadoCliente _filtroEstado = _FiltroEstadoCliente.activos;
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarClientes();
  }

  @override
  void dispose() {
    _busquedaController.dispose();
    super.dispose();
  }

  String get _estadoFiltro {
    switch (_filtroEstado) {
      case _FiltroEstadoCliente.activos:
        return 'activos';
      case _FiltroEstadoCliente.inactivos:
        return 'inactivos';
      case _FiltroEstadoCliente.todos:
        return 'todos';
    }
  }

  Future<void> _cargarClientes() async {
    setState(() {
      _cargando = true;
    });

    final clientes = await _repository.buscarClientes(
      _busquedaController.text,
      estado: _estadoFiltro,
    );

    if (!mounted) {
      return;
    }

    setState(() {
      _clientes = clientes;
      _cargando = false;
    });
  }

  Future<void> _abrirFormularioCliente([ClienteModel? cliente]) async {
    final guardado = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return _ClienteFormSheet(
          repository: _repository,
          cliente: cliente,
        );
      },
    );

    if (guardado == true) {
      await _cargarClientes();
    }
  }

  Future<void> _confirmarDesactivar(ClienteModel cliente) async {
    final id = cliente.id;

    if (id == null) {
      return;
    }

    final confirmar = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Desactivar cliente'),
          content: Text('Quieres desactivar "${cliente.nombre}"?'),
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
      await _repository.desactivarCliente(id);
      await _cargarClientes();
    }
  }

  Future<void> _reactivarCliente(ClienteModel cliente) async {
    final id = cliente.id;

    if (id == null) {
      return;
    }

    await _repository.reactivarCliente(id);
    await _cargarClientes();
  }

  void _cambiarFiltro(_FiltroEstadoCliente filtro) {
    setState(() {
      _filtroEstado = filtro;
    });

    _cargarClientes();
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
                    'Clientes',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                FilledButton.icon(
                  onPressed: () => _abrirFormularioCliente(),
                  icon: const Icon(Icons.add),
                  label: const Text('Agregar cliente'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _busquedaController,
              decoration: const InputDecoration(
                labelText: 'Buscar por nombre, RFC o ubicacion',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (_) => _cargarClientes(),
            ),
            const SizedBox(height: 12),
            SegmentedButton<_FiltroEstadoCliente>(
              segments: const [
                ButtonSegment(
                  value: _FiltroEstadoCliente.activos,
                  label: Text('Activos'),
                ),
                ButtonSegment(
                  value: _FiltroEstadoCliente.inactivos,
                  label: Text('Inactivos'),
                ),
                ButtonSegment(
                  value: _FiltroEstadoCliente.todos,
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
            else if (_clientes.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text('No hay clientes para mostrar'),
                ),
              )
            else
              ..._clientes.map(
                (cliente) => _ClienteListItem(
                  cliente: cliente,
                  onEditar: () => _abrirFormularioCliente(cliente),
                  onDesactivar: () => _confirmarDesactivar(cliente),
                  onReactivar: () => _reactivarCliente(cliente),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ClienteListItem extends StatelessWidget {
  const _ClienteListItem({
    required this.cliente,
    required this.onEditar,
    required this.onDesactivar,
    required this.onReactivar,
  });

  final ClienteModel cliente;
  final VoidCallback onEditar;
  final VoidCallback onDesactivar;
  final VoidCallback onReactivar;

  @override
  Widget build(BuildContext context) {
    final activo = cliente.activo == 1;
    final credito = cliente.tieneCredito == 1
        ? 'Credito: \$${cliente.limiteCredito.toStringAsFixed(2)}'
        : 'Sin credito';

    return Card(
      child: ListTile(
        title: Text('${cliente.id ?? '-'} - ${cliente.nombre}'),
        subtitle: Text(
          'RFC: ${cliente.rfc ?? '-'}\n'
          'Ubicacion: ${cliente.ubicacion ?? '-'}\n'
          '$credito | Estado: ${activo ? 'Activo' : 'Inactivo'}',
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

class _ClienteFormSheet extends StatefulWidget {
  const _ClienteFormSheet({
    required this.repository,
    this.cliente,
  });

  final ClienteRepository repository;
  final ClienteModel? cliente;

  @override
  State<_ClienteFormSheet> createState() => _ClienteFormSheetState();
}

class _ClienteFormSheetState extends State<_ClienteFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nombreController;
  late final TextEditingController _rfcController;
  late final TextEditingController _ubicacionController;
  late final TextEditingController _limiteCreditoController;
  bool _tieneCredito = false;
  bool _guardando = false;

  bool get _editando => widget.cliente != null;

  @override
  void initState() {
    super.initState();
    final cliente = widget.cliente;
    _nombreController = TextEditingController(text: cliente?.nombre ?? '');
    _rfcController = TextEditingController(text: cliente?.rfc ?? '');
    _ubicacionController = TextEditingController(text: cliente?.ubicacion ?? '');
    _limiteCreditoController = TextEditingController(
      text: cliente == null ? '0' : cliente.limiteCredito.toString(),
    );
    _tieneCredito = cliente?.tieneCredito == 1;
  }

  @override
  void dispose() {
    _nombreController.dispose();
    _rfcController.dispose();
    _ubicacionController.dispose();
    _limiteCreditoController.dispose();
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
      final rfc = _rfcController.text.trim();
      final ubicacion = _ubicacionController.text.trim();
      final cliente = ClienteModel(
        id: widget.cliente?.id,
        nombre: _nombreController.text.trim(),
        rfc: rfc.isEmpty ? null : rfc,
        ubicacion: ubicacion.isEmpty ? null : ubicacion,
        tieneCredito: _tieneCredito ? 1 : 0,
        limiteCredito: double.parse(_limiteCreditoController.text),
        activo: widget.cliente?.activo ?? 1,
      );

      if (_editando) {
        await widget.repository.actualizarCliente(cliente);
      } else {
        await widget.repository.insertarCliente(cliente);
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
      return 'Ingresa el nombre del cliente';
    }

    return null;
  }

  String? _validarLimiteCredito(String? value) {
    final limite = double.tryParse(value ?? '');

    if (!_tieneCredito) {
      return null;
    }

    if (limite == null || limite < 0) {
      return 'Ingresa un limite de credito de 0 o mayor';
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
                _editando ? 'Editar cliente' : 'Agregar cliente',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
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
                controller: _rfcController,
                decoration: const InputDecoration(
                  labelText: 'RFC',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _ubicacionController,
                decoration: const InputDecoration(
                  labelText: 'Ubicacion',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Tiene credito'),
                value: _tieneCredito,
                onChanged: (value) {
                  setState(() {
                    _tieneCredito = value;
                  });
                },
              ),
              TextFormField(
                controller: _limiteCreditoController,
                decoration: const InputDecoration(
                  labelText: 'Limite de credito',
                  border: OutlineInputBorder(),
                ),
                enabled: _tieneCredito,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                ],
                validator: _validarLimiteCredito,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _guardando ? null : _guardar,
                child: Text(
                  _guardando
                      ? 'Guardando...'
                      : _editando
                          ? 'Actualizar cliente'
                          : 'Guardar cliente',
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
