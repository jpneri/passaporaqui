import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import 'package:carris_passageiro/services/preferences_service.dart';

/// Serviço global que atualiza e persiste a localização do utilizador
/// quando há permissão. Deve ser chamado ao carregar páginas pós-fluxo.
class LocationService {
  LocationService(this._preferencesService);

  final PreferencesService _preferencesService;

  /// Verifica permissão, obtém a posição atual e guarda em SharedPreferences.
  /// Não faz nada se a permissão não estiver concedida.
  Future<void> updateUserLocationIfAllowed() async {
    final status = await Permission.locationWhenInUse.status;
    if (!status.isGranted) return;
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
      );
      await _preferencesService.setUserLocation(
        position.latitude,
        position.longitude,
      );
    } catch (_) {
      // Falha silenciosa (GPS desligado, sem sinal, etc.)
    }
  }
}
