import 'dart:math' as math;

import 'package:flutter/widgets.dart' show Offset;
import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Grupo de marcadores próximos que usam o mesmo ícone.
///
/// No mapa ele aparece como um único marcador com o ícone dos clientes, sem
/// contador. O toque aproxima até abrir o grupo.
class RoteiroCluster {
  RoteiroCluster({
    required this.id,
    required this.representative,
    required this.members,
    LatLng? position,
    this.primary = true,
  }) : position = position ?? representative.position;

  final String id;

  /// Tipo com mais clientes da área: fica exatamente sobre um cliente real e
  /// por cima dos demais tipos, que ficam ao lado dele.
  final bool primary;

  /// Membro mais próximo do centro do grupo; dá ícone (e id) ao marcador.
  final Marker representative;
  final List<Marker> members;

  /// Onde o marcador do grupo é desenhado. O tipo principal fica sobre um
  /// cliente real; os demais tipos da área ficam logo ao lado.
  final LatLng position;

  int get count => members.length;

  /// Retângulo que envolve todos os membros (usado para "abrir" o grupo).
  LatLngBounds get bounds {
    var minLat = double.infinity;
    var maxLat = -double.infinity;
    var minLng = double.infinity;
    var maxLng = -double.infinity;
    for (final marker in members) {
      final p = marker.position;
      minLat = math.min(minLat, p.latitude);
      maxLat = math.max(maxLat, p.latitude);
      minLng = math.min(minLng, p.longitude);
      maxLng = math.max(maxLng, p.longitude);
    }
    return LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );
  }
}

class RoteiroClusterResult {
  const RoteiroClusterResult({required this.singles, required this.clusters});

  /// Marcadores exibidos individualmente (com título flutuante).
  final List<Marker> singles;

  /// Grupos exibidos como um único ícone.
  final List<RoteiroCluster> clusters;
}

/// Agrupamento por distância (por zoom) e ícone + recorte pela área visível.
///
/// Mesma ideia de mapas de tráfego em tempo real: só o que está na tela (mais
/// uma margem) é enviado ao mapa e, com o mapa afastado, pontos próximos que
/// usam o mesmo ícone (mesmo dia/periodicidade) aparecem uma vez só. Cada
/// área mostra no máximo [maxIconsPerCell] tipos de ícone (os com mais
/// clientes), lado a lado; os demais aparecem ao aproximar. A partir de
/// [maxClusterZoom] todos os pontos visíveis aparecem individualmente.
///
/// É Dart puro e síncrono: o custo é O(n) sobre a lista em memória, que é
/// desprezível perto do custo de criar milhares de marcadores no mapa.
class RoteiroMarkerClusterer {
  const RoteiroMarkerClusterer({
    this.cellSize = 80,
    this.maxClusterZoom = 15,
    this.minClusterSize = 2,
    this.maxIconsPerCell = 3,
    this.iconSpacing = 12,
  });

  /// Raio do agrupamento, em pixels de tela: pontos a até essa distância de
  /// um ponto-semente entram no mesmo grupo.
  final double cellSize;

  /// Zoom a partir do qual nada é agrupado.
  final double maxClusterZoom;

  /// Quantidade mínima de pontos numa célula para virar grupo. Abaixo disso
  /// os pontos aparecem individualmente, com título.
  final int minClusterSize;

  /// Máximo de tipos de ícone exibidos por célula com o mapa afastado.
  final int maxIconsPerCell;

  /// Deslocamento, em pixels de tela, dos tipos secundários de uma área em
  /// relação ao principal (que fica sobre o cliente real). Pequeno de
  /// propósito: no litoral um deslocamento maior jogava o ícone no mar.
  final double iconSpacing;

  RoteiroClusterResult cluster(
    Iterable<Marker> markers, {
    required double zoom,
    LatLngBounds? bounds,
  }) {
    final inView = bounds == null
        ? markers.toList(growable: false)
        : markers.where((m) => contains(bounds, m.position)).toList();

    if (zoom >= maxClusterZoom) {
      return RoteiroClusterResult(singles: inView, clusters: const []);
    }

    // Marcador arrastável (ex.: "Alterar coordenadas") nunca é escondido.
    final singles = <Marker>[];

    // Zoom inteiro deixa as células estáveis durante pequenos ajustes.
    final z = zoom.floor().clamp(0, 30);
    final worldSize = 256.0 * math.pow(2, z);

    // Agrupamento por distância (raio = [cellSize] px): cada ponto ainda livre
    // vira "semente" e absorve os vizinhos dentro do raio. Diferente de uma
    // grade fixa, uma cidade na divisa de duas células não vira dois grupos.
    final candidates = <Marker>[];
    for (final marker in inView) {
      if (marker.draggable) {
        singles.add(marker);
      } else {
        candidates.add(marker);
      }
    }
    final pixels = [
      for (final m in candidates) _project(m.position) * worldSize,
    ];
    // Ordem estável (norte -> sul, oeste -> leste) para os grupos não mudarem
    // a cada recálculo.
    final order = List<int>.generate(candidates.length, (i) => i)
      ..sort((a, b) {
        final dy = pixels[a].dy.compareTo(pixels[b].dy);
        return dy != 0 ? dy : pixels[a].dx.compareTo(pixels[b].dx);
      });

    int bucketOf(int bx, int by) => by * 1000003 + bx;
    final buckets = <int, List<int>>{};
    for (var i = 0; i < candidates.length; i++) {
      final p = pixels[i];
      buckets
          .putIfAbsent(
            bucketOf((p.dx / cellSize).floor(), (p.dy / cellSize).floor()),
            () => <int>[],
          )
          .add(i);
    }

    final assigned = List<bool>.filled(candidates.length, false);
    final clusters = <RoteiroCluster>[];
    for (final seed in order) {
      if (assigned[seed]) continue;
      final origin = pixels[seed];
      final bx = (origin.dx / cellSize).floor();
      final by = (origin.dy / cellSize).floor();
      final area = <Marker>[];
      for (var x = bx - 1; x <= bx + 1; x++) {
        for (var y = by - 1; y <= by + 1; y++) {
          for (final j in buckets[bucketOf(x, y)] ?? const <int>[]) {
            if (assigned[j]) continue;
            if ((pixels[j] - origin).distance > cellSize) continue;
            assigned[j] = true;
            area.add(candidates[j]);
          }
        }
      }

      if (area.length < minClusterSize) {
        singles.addAll(area);
        continue;
      }

      final byIcon = <int, List<Marker>>{};
      for (final m in area) {
        byIcon.putIfAbsent(iconKey(m.icon), () => <Marker>[]).add(m);
      }
      final cell = candidates[seed].markerId.value;

      // Tipos com mais clientes primeiro; os demais só ao aproximar.
      final groups = byIcon.entries.toList()
        ..sort((a, b) => b.value.length.compareTo(a.value.length));
      final shown = groups.take(maxIconsPerCell).toList();

      // O tipo principal fica exatamente sobre a semente (um cliente real),
      // então nunca cai fora da terra; os demais ficam à direita/esquerda.
      // Sementes ficam a mais de [cellSize] px umas das outras, então grupos
      // vizinhos não se sobrepõem.
      for (var i = 0; i < shown.length; i++) {
        final members = shown[i].value;
        final primary = i == 0;
        final position = primary
            ? candidates[seed].position
            : _unproject(
                (origin + Offset(i == 1 ? iconSpacing : -iconSpacing, 0)) /
                    worldSize,
              );
        clusters.add(
          RoteiroCluster(
            id: 'roteiro_cluster_${z}_${cell}_${shown[i].key}',
            representative: _nearestToCenter(members),
            members: members,
            position: position,
            primary: primary,
          ),
        );
      }
    }

    return RoteiroClusterResult(singles: singles, clusters: clusters);
  }

  static final Expando<int> _iconKeys = Expando<int>('roteiroIconKey');

  /// Identifica o ícone pelo conteúdo (`toJson`: asset, tamanho ou bytes).
  /// Calculado uma vez por instância de [BitmapDescriptor].
  static int iconKey(BitmapDescriptor icon) =>
      _iconKeys[icon] ??= _deepHash(icon.toJson());

  static int _deepHash(Object? value) {
    if (value is List) return Object.hashAll(value.map(_deepHash));
    if (value is Map) {
      return Object.hashAllUnordered(
        value.entries
            .map((e) => Object.hash(_deepHash(e.key), _deepHash(e.value))),
      );
    }
    return value.hashCode;
  }

  static Marker _nearestToCenter(List<Marker> members) {
    var lat = 0.0;
    var lng = 0.0;
    for (final m in members) {
      lat += m.position.latitude;
      lng += m.position.longitude;
    }
    lat /= members.length;
    lng /= members.length;

    var best = members.first;
    var bestDistance = double.infinity;
    for (final m in members) {
      final dLat = m.position.latitude - lat;
      final dLng = m.position.longitude - lng;
      final distance = dLat * dLat + dLng * dLng;
      if (distance < bestDistance) {
        bestDistance = distance;
        best = m;
      }
    }
    return best;
  }

  /// Pontos para enquadrar a câmera, sem os muito distantes do conjunto.
  ///
  /// Ex.: atendimentos gravados no emulador Android (Califórnia) no meio de
  /// clientes no Brasil faziam o mapa abrir mostrando dois continentes. Um
  /// ponto fica de fora quando está a mais de `max(minOutlierKm, 4 × distância
  /// mediana)` do centro (mediana de lat/lng). Os pontos continuam no mapa;
  /// só não entram no enquadramento. Se sobrar metade ou menos, nada é
  /// descartado.
  static List<LatLng> withoutOutliers(
    List<LatLng> points, {
    double minOutlierKm = 2000,
  }) {
    if (points.length < 3) return points;

    double median(List<double> values) {
      final sorted = [...values]..sort();
      final mid = sorted.length ~/ 2;
      return sorted.length.isOdd
          ? sorted[mid]
          : (sorted[mid - 1] + sorted[mid]) / 2;
    }

    final center = LatLng(
      median([for (final p in points) p.latitude]),
      median([for (final p in points) p.longitude]),
    );
    final distances = [for (final p in points) distanceKm(center, p)];
    final limit = math.max(minOutlierKm, 4 * median(distances));

    final kept = [
      for (var i = 0; i < points.length; i++)
        if (distances[i] <= limit) points[i],
    ];
    return kept.length * 2 > points.length ? kept : points;
  }

  /// Distância em km pela fórmula de haversine.
  static double distanceKm(LatLng a, LatLng b) {
    const earthRadiusKm = 6371.0;
    double rad(double deg) => deg * math.pi / 180;
    final dLat = rad(b.latitude - a.latitude);
    final dLng = rad(b.longitude - a.longitude);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(a.latitude)) *
            math.cos(rad(b.latitude)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * earthRadiusKm * math.asin(math.min(1.0, math.sqrt(h)));
  }

  /// Aumenta o retângulo em [factor] de cada lado, para que pontos logo fora
  /// da tela já estejam carregados ao arrastar.
  static LatLngBounds expand(LatLngBounds bounds, double factor) {
    final sw = bounds.southwest;
    final ne = bounds.northeast;
    final latPad = (ne.latitude - sw.latitude).abs() * factor;
    var lngSpan = ne.longitude - sw.longitude;
    if (lngSpan < 0) lngSpan += 360;
    final lngPad = lngSpan * factor;

    if (lngSpan + 2 * lngPad >= 360) {
      return LatLngBounds(
        southwest: LatLng(math.max(-90, sw.latitude - latPad), -180),
        northeast: LatLng(math.min(90, ne.latitude + latPad), 180),
      );
    }

    double wrap(double lng) => ((lng + 180) % 360 + 360) % 360 - 180;

    return LatLngBounds(
      southwest: LatLng(
        math.max(-90, sw.latitude - latPad),
        wrap(sw.longitude - lngPad),
      ),
      northeast: LatLng(
        math.min(90, ne.latitude + latPad),
        wrap(ne.longitude + lngPad),
      ),
    );
  }

  /// `contains` que também trata o retângulo cruzando o antimeridiano.
  static bool contains(LatLngBounds bounds, LatLng p) {
    final sw = bounds.southwest;
    final ne = bounds.northeast;
    if (p.latitude < sw.latitude || p.latitude > ne.latitude) return false;
    if (sw.longitude <= ne.longitude) {
      return p.longitude >= sw.longitude && p.longitude <= ne.longitude;
    }
    return p.longitude >= sw.longitude || p.longitude <= ne.longitude;
  }

  static LatLng _unproject(Offset p) {
    final lng = p.dx * 360 - 180;
    final m = (0.5 - p.dy) * 2 * math.pi;
    final lat = (2 * math.atan(math.exp(m)) - math.pi / 2) * 180 / math.pi;
    return LatLng(lat, lng);
  }

  /// Web Mercator normalizado (0..1), igual ao usado pelo Google Maps.
  static Offset _project(LatLng p) {
    final x = (p.longitude + 180) / 360;
    final sinY =
        math.sin(p.latitude * math.pi / 180).clamp(-0.9999, 0.9999).toDouble();
    final y = 0.5 - math.log((1 + sinY) / (1 - sinY)) / (4 * math.pi);
    return Offset(x, y);
  }
}
