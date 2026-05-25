import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:kalex_ruta/data/repositories/configuracion_impresora_repository.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

class PrinterService {
  final _configuracionImpresoraRepository =
      ConfiguracionImpresoraRepository();

  static BluetoothInfo? _selectedPrinter;

  BluetoothInfo? get selectedPrinter => _selectedPrinter;

  void selectPrinter(BluetoothInfo printer) {
    _selectedPrinter = printer;
  }

  Future<bool> isBluetoothAvailable() async {
    return PrintBluetoothThermal.bluetoothEnabled;
  }

  Future<List<BluetoothInfo>> getPairedDevices() async {
    return PrintBluetoothThermal.pairedBluetooths;
  }

  Future<bool> connect(BluetoothInfo printer) async {
    return PrintBluetoothThermal.connect(macPrinterAddress: printer.macAdress);
  }

  Future<bool> connectByAddress(String address) async {
    return PrintBluetoothThermal.connect(macPrinterAddress: address);
  }

  Future<bool> isConnected() async {
    return PrintBluetoothThermal.connectionStatus;
  }

  Future<bool> disconnect() async {
    return PrintBluetoothThermal.disconnect;
  }

  Future<bool> printTest([BluetoothInfo? printer]) async {
    final bytes = await _buildTextBytes(
      '''
KALEX RUTA
Prueba de impresora
MP58C7 / ESC-POS 58mm

Impresion correcta.
''',
    );

    return _printBytesWithConnection(printer, bytes);
  }

  Future<bool> printTicketText({
    BluetoothInfo? printer,
    required String ticketText,
  }) async {
    final bytes = await _buildTextBytes(ticketText);

    return _printBytesWithConnection(printer, bytes);
  }

  Future<List<int>> _buildTextBytes(String text) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    final bytes = <int>[
      ...generator.reset(),
      ...generator.text(
        text,
        styles: const PosStyles(
          align: PosAlign.left,
          codeTable: 'CP1252',
        ),
      ),
      ...generator.feed(3),
    ];

    return bytes;
  }

  Future<bool> _printBytesWithConnection(
    BluetoothInfo? printer,
    List<int> bytes,
  ) async {
    try {
      final address = await _resolvePrinterAddress(printer);
      final alreadyConnected = await isConnected();

      if (alreadyConnected) {
        await disconnect();
        await Future<void>.delayed(const Duration(milliseconds: 400));
      }

      final connected = await connectByAddress(address);

      if (!connected) {
        throw StateError('No se pudo conectar con la impresora.');
      }

      await Future<void>.delayed(const Duration(milliseconds: 500));

      final printed = await PrintBluetoothThermal.writeBytes(bytes);

      if (!printed) {
        throw StateError('No se pudieron enviar los datos a la impresora.');
      }

      await Future<void>.delayed(const Duration(milliseconds: 500));

      return true;
    } catch (error) {
      throw StateError('Error de impresion Bluetooth: $error');
    } finally {
      try {
        final connected = await isConnected();

        if (connected) {
          await disconnect();
          await Future<void>.delayed(const Duration(milliseconds: 400));
        }
      } catch (_) {
        // Se intenta liberar la impresora aunque la desconexion falle.
      }
    }
  }

  Future<String> _resolvePrinterAddress(BluetoothInfo? printer) async {
    if (printer != null) {
      return printer.macAdress;
    }

    if (_selectedPrinter != null) {
      return _selectedPrinter!.macAdress;
    }

    final savedPrinter =
        await _configuracionImpresoraRepository.obtenerImpresoraGuardada();
    final savedAddress = savedPrinter?.direccionImpresora;

    if (savedAddress == null || savedAddress.trim().isEmpty) {
      throw StateError('No hay impresora predeterminada configurada.');
    }

    return savedAddress;
  }
}
