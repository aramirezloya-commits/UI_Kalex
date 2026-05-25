import 'package:flutter/material.dart';

import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';

class ConfiguracionServidorScreen extends StatefulWidget {
  const ConfiguracionServidorScreen({super.key});

  @override
  State<ConfiguracionServidorScreen> createState() =>
      _ConfiguracionServidorScreenState();
}

class _ConfiguracionServidorScreenState
    extends State<ConfiguracionServidorScreen> {
  final AppConfig _appConfig = AppConfig();
  final TextEditingController _apiUrlController = TextEditingController();

  bool _cargando = true;
  bool _probandoConexion = false;
  String _estado = '';

  @override
  void initState() {
    super.initState();
    _cargarConfiguracion();
  }

  @override
  void dispose() {
    _apiUrlController.dispose();
    super.dispose();
  }

  Future<void> _cargarConfiguracion() async {
    final apiUrl = await _appConfig.obtenerApiUrl();

    if (!mounted) {
      return;
    }

    setState(() {
      _apiUrlController.text = apiUrl;
      _cargando = false;
    });
  }

  Future<void> _guardarConfiguracion() async {
    final apiUrl = _apiUrlController.text.trim();

    await _appConfig.guardarApiUrl(apiUrl);
    await _appConfig.guardarModoConexion(apiUrl.isEmpty ? 'local' : 'online');

    if (!mounted) {
      return;
    }

    setState(() {
      _estado = apiUrl.isEmpty
          ? 'Configuracion guardada. La app continuara en modo local.'
          : 'Configuracion guardada. La app queda preparada para modo online.';
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Configuracion de servidor guardada')),
    );
  }

  Future<void> _probarConexion() async {
    setState(() {
      _probandoConexion = true;
      _estado = 'Probando conexion con el servidor...';
    });

    final response = await ApiClient().get('/health');

    if (!mounted) {
      return;
    }

    final ok = response['ok'] == true;
    final error = response['error']?.toString();

    setState(() {
      _probandoConexion = false;
      _estado = ok
          ? 'Conexion exitosa con el servidor.'
          : 'No se pudo conectar con el servidor. ${error ?? 'Verifica la URL configurada.'}';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Configuracion de servidor')),
      body: _cargando
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                TextField(
                  controller: _apiUrlController,
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'URL de la API',
                    hintText: 'https://servidor.com/api',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: _guardarConfiguracion,
                  child: const Text('Guardar'),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: _probandoConexion ? null : _probarConexion,
                  child: _probandoConexion
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Probar conexion'),
                ),
                if (_estado.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Text(_estado, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ],
            ),
    );
  }
}
