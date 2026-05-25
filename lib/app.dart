import 'package:flutter/material.dart';

import 'routes/app_routes.dart';

class KalexRutaApp extends StatelessWidget {
  const KalexRutaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KALEX RUTA',
      debugShowCheckedModeBanner: false,
      initialRoute: AppRoutes.inicio,
      routes: AppRoutes.routes,
    );
  }
}
