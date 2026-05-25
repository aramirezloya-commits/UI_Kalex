import 'package:kalex_ruta/data/repositories/configuracion_sistema_repository.dart';

class PinRepository {
  PinRepository({
    ConfiguracionSistemaRepository? configuracionSistemaRepository,
  }) : _configuracionSistemaRepository =
           configuracionSistemaRepository ?? ConfiguracionSistemaRepository();

  static const String clavePinOperativo = 'pin_operativo';
  static const String clavePinAdmin = 'pin_admin';

  static const String pinOperativoDefault = '1234';
  static const String pinAdminDefault = '0000';

  final ConfiguracionSistemaRepository _configuracionSistemaRepository;

  Future<bool> validarPinOperativo(String pin) async {
    final pinGuardado = await _obtenerPin(
      clavePinOperativo,
      pinOperativoDefault,
    );

    return pinGuardado == pin.trim();
  }

  Future<bool> validarPinAdmin(String pin) async {
    final pinGuardado = await _obtenerPin(clavePinAdmin, pinAdminDefault);

    return pinGuardado == pin.trim();
  }

  Future<void> actualizarPinOperativo(String pin) async {
    _validarPin(pin);
    await _configuracionSistemaRepository.actualizarConfiguracion(
      clavePinOperativo,
      pin.trim(),
    );
  }

  Future<void> actualizarPinAdmin(String pin) async {
    _validarPin(pin);
    await _configuracionSistemaRepository.actualizarConfiguracion(
      clavePinAdmin,
      pin.trim(),
    );
  }

  Future<String> _obtenerPin(String clave, String valorDefault) async {
    try {
      return await _configuracionSistemaRepository.obtenerConfiguracion(clave);
    } on ArgumentError {
      await _configuracionSistemaRepository.actualizarConfiguracion(
        clave,
        valorDefault,
      );

      return valorDefault;
    }
  }

  void _validarPin(String pin) {
    final pinLimpio = pin.trim();

    if (pinLimpio.length < 4) {
      throw ArgumentError('El PIN debe tener al menos 4 caracteres.');
    }

    if (!RegExp(r'^\d+$').hasMatch(pinLimpio)) {
      throw ArgumentError('El PIN solo debe contener numeros.');
    }
  }
}
