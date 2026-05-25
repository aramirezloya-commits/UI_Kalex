import 'package:flutter/material.dart';
import 'package:kalex_ruta/features/admin/screens/cambiar_nip_screen.dart';
import 'package:kalex_ruta/features/admin/screens/configuracion_negocio_screen.dart';
import 'package:kalex_ruta/features/admin/screens/admin_login_screen.dart';
import 'package:kalex_ruta/features/admin/screens/admin_screen.dart';
import 'package:kalex_ruta/features/auth/screens/acceso_operativo_screen.dart';
import 'package:kalex_ruta/features/clientes/screens/clientes_screen.dart';
import 'package:kalex_ruta/features/cobranza/screens/cobranza_screen.dart';
import 'package:kalex_ruta/features/productos/screens/productos_screen.dart';
import 'package:kalex_ruta/features/punto_venta/screens/punto_venta_screen.dart';
import 'package:kalex_ruta/features/reposiciones/screens/historial_reposiciones_screen.dart';
import 'package:kalex_ruta/features/reposiciones/screens/reposiciones_caducidad_screen.dart';
import 'package:kalex_ruta/features/rutas/screens/ruta_screen.dart';
import 'package:kalex_ruta/features/splash/screens/splash_screen.dart';
import 'package:kalex_ruta/features/ticket/screens/ticket_screen.dart';
import 'package:kalex_ruta/features/ventas/screens/historial_ventas_screen.dart';
import 'package:kalex_ruta/features/welcome/screens/welcome_screen.dart';

class AppRoutes {
  static const String accesoOperativo = '/acceso-operativo';
  static const String inicio = '/';
  static const String welcome = '/welcome';
  static const String menuOperativo = '/menu-operativo';
  static const String productos = '/productos';
  static const String clientes = '/clientes';
  static const String cobranza = '/cobranza';
  static const String configuracionNegocio = '/configuracion-negocio';
  static const String puntoVenta = '/punto-venta';
  static const String historialVentas = '/historial-ventas';
  static const String adminLogin = '/admin-login';
  static const String admin = '/admin';
  static const String cambiarNip = '/cambiar-nip';
  static const String ticket = '/ticket';
  static const String ruta = '/ruta';
  static const String reposicionesCaducidad = '/reposiciones-caducidad';
  static const String historialReposiciones = '/historial-reposiciones';

  static Map<String, WidgetBuilder> get routes {
    return {
      accesoOperativo: (_) => const AccesoOperativoScreen(),
      inicio: (_) => const SplashScreen(),
      welcome: (_) => const WelcomeScreen(),
      menuOperativo: (_) => const _PlaceholderScreen(),
      productos: (_) => const ProductosScreen(),
      clientes: (_) => const ClientesScreen(),
      cobranza: (_) => const CobranzaScreen(),
      configuracionNegocio: (_) => const ConfiguracionNegocioScreen(),
      puntoVenta: (_) => const PuntoVentaScreen(),
      historialVentas: (_) => const HistorialVentasScreen(),
      adminLogin: (_) => const AdminLoginScreen(),
      admin: (_) => const AdminScreen(),
      cambiarNip: (_) => const CambiarNipScreen(),
      ruta: (_) => const RutaScreen(),
      reposicionesCaducidad: (_) => const ReposicionesCaducidadScreen(),
      historialReposiciones: (_) => const HistorialReposicionesScreen(),
      ticket: (context) {
        final ventaId = ModalRoute.of(context)!.settings.arguments as int;

        return TicketScreen(ventaId: ventaId);
      },
    };
  }
}

class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('KALEX RUTA')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.puntoVenta);
              },
              child: const Text('Abrir punto de venta'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.historialVentas);
              },
              child: const Text('Abrir historial de ventas'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.cobranza);
              },
              child: const Text('Cobranza'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.ruta);
              },
              child: const Text('Ruta / Corte'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(
                  context,
                ).pushNamed(AppRoutes.reposicionesCaducidad);
              },
              child: const Text('Reposiciones por caducidad'),
            ),
            const SizedBox(height: 12),
            OutlinedButton(
              onPressed: () {
                Navigator.of(context).pushNamed(AppRoutes.adminLogin);
              },
              child: const Text('Admin'),
            ),
          ],
        ),
      ),
    );
  }
}
