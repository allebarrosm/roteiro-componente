import 'dart:convert';

import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

/// Resultado da verificação de Street View.
///
/// Quando [available] é `true`, [coordinate] traz a coordenada retornada pela
/// API (o Google pode ajustar levemente o ponto para o panorama mais próximo).
class RoteiroStreetViewResult {
  const RoteiroStreetViewResult({
    required this.available,
    this.coordinate,
  });

  final bool available;
  final LatLng? coordinate;

  static const RoteiroStreetViewResult unavailable =
      RoteiroStreetViewResult(available: false);
}

/// Verifica se existe panorama para o ponto.
abstract interface class RoteiroStreetViewService {
  Future<RoteiroStreetViewResult> verify(LatLng coordinate);
}

/// Libera o botão sem consultar a API.
///
/// Útil quando o app ainda não tem a chave da Street View Metadata API; o
/// plugin nativo decide se exibe o panorama.
class AlwaysAvailableStreetViewService implements RoteiroStreetViewService {
  const AlwaysAvailableStreetViewService();

  @override
  Future<RoteiroStreetViewResult> verify(LatLng coordinate) async =>
      RoteiroStreetViewResult(available: true, coordinate: coordinate);
}

/// Verificação na Street View Metadata API:
/// `GET /maps/api/streetview/metadata?key=...&location=lat,lng&radius=...`.
///
/// - `OK`: disponível, no ponto do panorama mais próximo (`location`);
/// - `ZERO_RESULTS` / `NOT_FOUND`: indisponível;
/// - falha na consulta (rede, cota, chave recusada...): não diz se há
///   panorama, então fica disponível no próprio ponto e o Street View tenta
///   abrir, como em [AlwaysAvailableStreetViewService].
class GoogleStreetViewService implements RoteiroStreetViewService {
  GoogleStreetViewService({
    required this.apiKey,
    http.Client? client,
    this.timeout = const Duration(seconds: 10),
    this.radius = 200,
  }) : _client = client ?? http.Client();

  final String apiKey;
  final Duration timeout;

  /// Distância máxima, em metros, entre o ponto e o panorama. O padrão da API
  /// é 50 m, pouco para clientes cujo pino fica longe da rua.
  final int radius;

  final http.Client _client;

  @override
  Future<RoteiroStreetViewResult> verify(LatLng coordinate) async {
    if (apiKey.trim().isEmpty) {
      return RoteiroStreetViewResult.unavailable;
    }

    // Sem resposta conclusiva (ou `OK` sem location): o próprio ponto.
    final samePoint = RoteiroStreetViewResult(
      available: true,
      coordinate: coordinate,
    );

    try {
      final uri = Uri.https(
        'maps.googleapis.com',
        '/maps/api/streetview/metadata',
        <String, String>{
          'key': apiKey,
          'location': '${coordinate.latitude},${coordinate.longitude}',
          'radius': '$radius',
        },
      );

      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) return samePoint;

      final decoded = jsonDecode(response.body);
      if (decoded is! Map) return samePoint;

      final status = decoded['status'];
      if (status == 'ZERO_RESULTS' || status == 'NOT_FOUND') {
        return RoteiroStreetViewResult.unavailable;
      }
      if (status != 'OK') return samePoint;

      final location = decoded['location'];
      if (location is Map) {
        final lat = (location['lat'] as num?)?.toDouble();
        final lng = (location['lng'] as num?)?.toDouble();
        if (lat != null && lng != null) {
          return RoteiroStreetViewResult(
            available: true,
            coordinate: LatLng(lat, lng),
          );
        }
      }
      return samePoint;
    } catch (_) {
      return samePoint;
    }
  }
}
