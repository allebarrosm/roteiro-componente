import 'dart:convert';

import 'package:http/http.dart' as http;

import 'geo_point.dart';
import 'route_service.dart';

/// Cliente do OSRM (mesmo endpoint público usado hoje pelos três apps).
///
/// O servidor de demonstração (`router.project-osrm.org`) não tem SLA; para
/// produção, injete outro [baseUrl] ou outro [RouteService].
class OsrmRouteService implements RouteService {
  OsrmRouteService({
    this.baseUrl = 'https://router.project-osrm.org',
    this.timeout = const Duration(seconds: 10),
    http.Client? client,
  }) : _client = client ?? _sharedClient;

  final String baseUrl;
  final Duration timeout;
  final http.Client _client;

  /// Um único cliente HTTP para todas as instâncias sem `client` injetado:
  /// os apps criam um serviço por cálculo, e cada `http.Client()` novo abria
  /// conexões que nunca eram fechadas nem reaproveitadas.
  static final http.Client _sharedClient = http.Client();

  /// Rotas já calculadas nesta sessão, por servidor + sequência de pontos.
  /// Trocar filtro de dia/periodicidade ou editar um cliente recalcula só os
  /// grupos cujos pontos mudaram.
  static final Map<String, Future<List<GeoPoint>>> _cache =
      <String, Future<List<GeoPoint>>>{};
  static const int _maxCacheEntries = 300;

  @override
  Future<List<GeoPoint>> route(List<GeoPoint> waypoints) {
    if (waypoints.length < 2) return Future.value(const []);

    final coordinates = waypoints
        .map((point) => '${point.longitude},${point.latitude}')
        .join(';');
    final key = '$baseUrl|$coordinates';

    final cached = _cache.remove(key);
    if (cached != null) {
      _cache[key] = cached; // mais recente vai para o fim
      return cached;
    }

    final future = _fetch(coordinates);
    _cache[key] = future;
    if (_cache.length > _maxCacheEntries) _cache.remove(_cache.keys.first);
    // Falha (lista vazia) não fica no cache: tenta de novo na próxima vez.
    future.then((points) {
      if (points.isEmpty && identical(_cache[key], future)) _cache.remove(key);
    });
    return future;
  }

  Future<List<GeoPoint>> _fetch(String coordinates) async {
    try {
      final uri = Uri.parse(
        '$baseUrl/route/v1/driving/$coordinates'
        '?overview=simplified&geometries=geojson&steps=false',
      );

      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) return const [];

      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) return const [];

      final routes = decoded['routes'];
      if (routes is! List || routes.isEmpty) return const [];

      final first = routes.first;
      if (first is! Map) return const [];

      final geometry = first['geometry'];
      if (geometry is! Map) return const [];

      final coordinatesJson = geometry['coordinates'];
      if (coordinatesJson is! List) return const [];

      return coordinatesJson
          .whereType<List>()
          .map(
            (pair) => GeoPoint(
              (pair[1] as num).toDouble(),
              (pair[0] as num).toDouble(),
            ),
          )
          .toList(growable: false);
    } catch (_) {
      // Igual aos apps: falha de rota não derruba a tela.
      return const [];
    }
  }
}
