import 'package:flutter/material.dart';
import 'package:kalex_ruta/data/models/configuracion_negocio_model.dart';
import 'package:kalex_ruta/data/models/detalle_venta_model.dart';
import 'package:kalex_ruta/data/models/venta_model.dart';
import 'package:kalex_ruta/data/repositories/configuracion_repository.dart';
import 'package:kalex_ruta/data/repositories/venta_repository.dart';
import 'package:kalex_ruta/features/ticket/services/printer_service.dart';
import 'package:kalex_ruta/features/ticket/services/ticket_formatter.dart';
import 'package:kalex_ruta/features/ticket/widgets/ticket_preview.dart';

class TicketScreen extends StatefulWidget {
  const TicketScreen({
    super.key,
    required this.ventaId,
  });

  final int ventaId;

  @override
  State<TicketScreen> createState() => _TicketScreenState();
}

class _TicketScreenState extends State<TicketScreen> {
  final _configuracionRepository = ConfiguracionRepository();
  final _repository = VentaRepository();
  final _formatter = TicketFormatter();
  final _printerService = PrinterService();

  VentaModel? _venta;
  ConfiguracionNegocioModel _configuracion = const ConfiguracionNegocioModel();
  List<DetalleVentaModel> _detalles = [];
  bool _cargando = true;
  bool _imprimiendo = false;

  @override
  void initState() {
    super.initState();
    _cargarTicket();
  }

  Future<void> _cargarTicket() async {
    setState(() {
      _cargando = true;
    });

    final venta = await _repository.obtenerVentaPorId(widget.ventaId);
    final detalles = await _repository.obtenerDetallePorVenta(widget.ventaId);
    final configuracion =
        await _configuracionRepository.obtenerConfiguracion();

    if (!mounted) {
      return;
    }

    setState(() {
      _venta = venta;
      _configuracion = configuracion;
      _detalles = detalles;
      _cargando = false;
    });
  }

  void _volverAlPuntoVenta() {
    Navigator.of(context).pushNamedAndRemoveUntil(
      '/punto-venta',
      (route) => route.isFirst,
    );
  }

  Future<void> _imprimirTicket() async {
    final venta = _venta;

    if (venta == null) {
      _mostrarMensaje('No hay venta cargada para imprimir.');
      return;
    }

    setState(() {
      _imprimiendo = true;
    });

    try {
      final ticketText = _formatter.generarTextoTicket(
        venta: venta,
        detalles: _detalles,
        configuracion: _configuracion,
      );
      final impreso = await _printerService.printTicketText(
        ticketText: ticketText,
      );

      if (!mounted) {
        return;
      }

      _mostrarMensaje(
        impreso ? 'Ticket enviado a la impresora.' : 'No se pudo imprimir el ticket.',
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      _mostrarMensaje('No se pudo imprimir el ticket: $error');
    } finally {
      if (mounted) {
        setState(() {
          _imprimiendo = false;
        });
      }
    }
  }

  void _mostrarMensaje(String mensaje) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensaje)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final venta = _venta;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ticket'),
      ),
      body: SafeArea(
        child: _cargando
            ? const Center(child: CircularProgressIndicator())
            : venta == null
                ? const Center(
                    child: Text('No se encontro la venta solicitada'),
                  )
                : ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      TicketPreview(
                        venta: venta,
                        detalles: _detalles,
                        configuracion: _configuracion,
                      ),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _imprimiendo ? null : _imprimirTicket,
                        child: Text(
                          _imprimiendo ? 'Imprimiendo...' : 'Imprimir ticket',
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton(
                        onPressed: _volverAlPuntoVenta,
                        child: const Text('Volver al punto de venta'),
                      ),
                    ],
                  ),
      ),
    );
  }
}
