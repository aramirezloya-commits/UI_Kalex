import 'package:shared_preferences/shared_preferences.dart';

class AppConfig {
  static const String _apiUrlKey = 'api_url';
  static const String _modoConexionKey = 'modo_conexion';
  static const String _ultimoSyncKey = 'ultimo_sync';

  static const String modoLocal = 'local';

  Future<void> guardarApiUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiUrlKey, url.trim());
  }

  Future<String> obtenerApiUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_apiUrlKey) ?? '';
  }

  Future<void> guardarModoConexion(String modo) async {
    final prefs = await SharedPreferences.getInstance();
    final modoNormalizado = modo.trim();
    await prefs.setString(
      _modoConexionKey,
      modoNormalizado.isEmpty ? modoLocal : modoNormalizado,
    );
  }

  Future<String> obtenerModoConexion() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_modoConexionKey) ?? modoLocal;
  }

  Future<void> guardarUltimoSync(String fecha) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_ultimoSyncKey, fecha);
  }

  Future<String?> obtenerUltimoSync() async {
    final prefs = await SharedPreferences.getInstance();
    final fecha = prefs.getString(_ultimoSyncKey);

    if (fecha == null || fecha.isEmpty) {
      return null;
    }

    return fecha;
  }
}
