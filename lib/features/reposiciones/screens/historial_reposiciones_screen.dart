import 'package:flutter/material.dart';
import 'package:kalex_ruta/data/repositories/reposicion_caducidad_repository.dart';

class HistorialReposicionesScreen extends StatefulWidget {
  const HistorialReposicionesScreen({super.key});

  @override
  State<HistorialReposicionesScreen> createState() =>
      _HistorialReposicionesScreenState();
}

class _HistorialReposicionesScreenState
    extends State<HistorialReposicionesScreen> {
  final _repository = ReposicionCaducidadRepository();

  List<Map<String, dynamic>> _reposiciones = [];
  bool _cargando = true;

  @override
  void initState() {
    super.initState();
    _cargarHistorial();
  }

  Future<void> _cargarHistorial() async {
    setState(() {
      _cargando = true;
    });

    final reposiciones = await _repository.obtenerHistorialReposiciones();

    if (!mounted) {
      return;
    }

    setState(() {
      _reposiciones = reposiciones;
      _cargando = false;
    });
  }

  String _formatearFecha(String fecha) {
    final dateTime = DateTime.tryParse(fecha);

    if (dateTime == null) {
      return fecha;
    }

    return '${dateTime.day.toString().padLeft(2, '0')}/'
        '${dateTime.month.toString().padLeft(2, '0')}/'
        '${dateTime.year} '
        '${dateTime.hour.toString().padLeft(2, '0')}:'
        '${dateTime.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historial de reposiciones'),
        actions: [
          IconButton(
            onPressed: _cargarHistorial,
            icon: const Icon(Icons.refresh),
            tooltip: 'Recargar',
          ),
        ],
      ),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : RefreshIndicator(
                onRefresh: _cargarHistorial,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    if (_reposiciones.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: Center(
                          child: Text('No hay reposiciones registradas'),
                        ),
                      )
                    else
                      ..._reposiciones.map(
                        (reposicion) => Card(
                          child: ListTile(
                            title: Text(
                              '${reposicion['producto_id']} - '
                              '${reposicion['nombre_producto']}',
                            ),
                            subtitle: Text(
                              'Fecha: ${_formatearFecha(reposicion['fecha'] as String)}\n'
                              'Cliente: ${reposicion['cliente_nombre']}\n'
                              'Cantidad: ${reposicion['cantidad']}\n'
                              'Motivo: ${reposicion['motivo'] ?? '-'}',
                            ),
                            isThreeLine: false,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}
