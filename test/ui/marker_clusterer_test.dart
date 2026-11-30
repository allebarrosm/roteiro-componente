import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:roteiro/roteiro.dart';

final _red = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed);
final _blue = BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue);

Marker _m(String id, double lat, double lng, [BitmapDescriptor? icon]) =>
    Marker(
      markerId: MarkerId(id),
      position: LatLng(lat, lng),
      icon: icon ?? _red,
    );

void main() {
  const clusterer = RoteiroMarkerClusterer();

  // Dois pontos colados em São Paulo e um em Manaus.
  final markers = [
    _m('a', -23.5500, -46.6300),
    _m('b', -23.5501, -46.6301),
    _m('c', -3.1000, -60.0200),
  ];

  test('agrupa pontos próximos com o mapa afastado', () {
    final result = clusterer.cluster(markers, zoom: 5);

    expect(result.clusters, hasLength(1));
    expect(result.clusters.single.count, 2);
    expect(result.singles.map((m) => m.markerId.value), ['c']);
  });

  test('ícones diferentes na mesma área não se juntam', () {
    final mixed = [
      _m('r1', -23.5500, -46.6300),
      _m('r2', -23.5501, -46.6301),
      _m('r3', -23.5502, -46.6302),
      _m('b1', -23.5503, -46.6303, _blue),
      _m('b2', -23.5504, -46.6304, _blue),
    ];

    final result = clusterer.cluster(mixed, zoom: 5);

    expect(result.singles, isEmpty);
    expect(result.clusters, hasLength(2));
    final byIcon = {
      for (final c in result.clusters) c.representative.icon: c,
    };
    expect(byIcon[_red]!.count, 3);
    expect(byIcon[_blue]!.count, 2);
    // O representante é um ponto real do grupo (o mais perto da semente,
    // r1), com o ícone do grupo.
    expect(byIcon[_red]!.representative.markerId.value, 'r1');
  });

  test('agrupa ícones iguais mesmo sendo instâncias diferentes', () {
    // BackOffice cria um BitmapDescriptor novo por marcador.
    BitmapDescriptor asset() => BitmapDescriptor.defaultMarkerWithHue(10);
    final result = clusterer.cluster([
      _m('x1', -23.5500, -46.6300, asset()),
      _m('x2', -23.5501, -46.6301, asset()),
      _m('x3', -23.5502, -46.6302, asset()),
    ], zoom: 5);

    expect(result.singles, isEmpty);
    expect(result.clusters.single.count, 3);
  });

  test('marcador arrastável nunca é agrupado', () {
    final result = clusterer.cluster([
      _m('a', -23.5500, -46.6300),
      _m('b', -23.5501, -46.6301),
      Marker(
        markerId: const MarkerId('drag'),
        position: const LatLng(-23.5502, -46.6302),
        icon: _red,
        draggable: true,
      ),
    ], zoom: 5);

    expect(result.singles.map((m) => m.markerId.value), ['drag']);
    expect(result.clusters.single.count, 2);
  });

  test('no máximo 3 tipos de ícone por área, lado a lado', () {
    final icons = [
      for (var h = 0; h < 5; h++) BitmapDescriptor.defaultMarkerWithHue(h * 50),
    ];
    final markers = <Marker>[
      // tipo 0 com 5 clientes, 1 com 4, 2 com 3, 3 com 2, 4 com 1
      for (var t = 0; t < 5; t++)
        for (var k = 0; k < 5 - t; k++)
          _m('t${t}_$k', -23.55 + k * 1e-4, -46.63 + t * 1e-4, icons[t]),
    ];

    final result = clusterer.cluster(markers, zoom: 5);

    expect(result.singles, isEmpty);
    expect(result.clusters.map((c) => c.count), [5, 4, 3]);
    final positions = result.clusters.map((c) => c.position).toSet();
    expect(positions, hasLength(3), reason: 'ícones não se sobrepõem');

    // Todo ícone fica sobre um cliente real do próprio tipo (não cai no mar).
    for (final cluster in result.clusters) {
      expect(
          cluster.members.map((m) => m.position), contains(cluster.position));
    }
    expect(result.clusters.first.primary, isTrue);
    expect(result.clusters.skip(1).every((c) => !c.primary), isTrue);
  });

  test('ícones da área ficam em clientes reais que não se encostam', () {
    // Litoral: clientes em linha norte-sul; nada a leste (mar).
    final markers = <Marker>[
      for (var k = 0; k < 6; k++)
        _m('a$k', -23.95 + k * 0.02, -46.33, k.isEven ? null : _blue),
    ];

    final result = clusterer.cluster(markers, zoom: 9);

    expect(result.clusters, hasLength(2));
    final positions = markers.map((m) => m.position).toSet();
    for (final cluster in result.clusters) {
      expect(positions, contains(cluster.position));
      expect(cluster.position.longitude, -46.33);
    }
    expect(
      result.clusters[0].position,
      isNot(result.clusters[1].position),
    );
  });

  test('enquadramento ignora ponto muito distante (GPS do emulador)', () {
    final brasil = [
      for (var i = 0; i < 20; i++) LatLng(-23.5 + i * 0.3, -46.6 + i * 0.2),
    ];
    const mountainView = LatLng(37.42, -122.08);

    final kept = RoteiroMarkerClusterer.withoutOutliers(
      [...brasil, mountainView],
    );

    expect(kept, hasLength(20));
    expect(kept, isNot(contains(mountainView)));
  });

  test('enquadramento mantém clientes espalhados pelo país', () {
    const pontos = [
      LatLng(-23.55, -46.63), // São Paulo
      LatLng(-3.10, -60.02), // Manaus
      LatLng(-30.03, -51.23), // Porto Alegre
      LatLng(-8.05, -34.88), // Recife
    ];

    expect(RoteiroMarkerClusterer.withoutOutliers(pontos), pontos);
  });

  test('cliente sozinho na área aparece individualmente', () {
    final result = clusterer.cluster([
      _m('so', -23.55, -46.63),
      _m('longe', -3.10, -60.02, _blue),
    ], zoom: 5);

    expect(result.clusters, isEmpty);
    expect(result.singles, hasLength(2));
  });

  test('abre todos os pontos a partir do zoom máximo de agrupamento', () {
    final result = clusterer.cluster(markers, zoom: 15);

    expect(result.clusters, isEmpty);
    expect(result.singles, hasLength(3));
  });

  test('recorta pela área visível', () {
    final saoPaulo = LatLngBounds(
      southwest: const LatLng(-24, -47),
      northeast: const LatLng(-23, -46),
    );

    final result = clusterer.cluster(markers, zoom: 16, bounds: saoPaulo);

    expect(
      result.singles.map((m) => m.markerId.value),
      unorderedEquals(['a', 'b']),
    );
  });

  test('expand aumenta a área e trata o antimeridiano', () {
    final bounds = LatLngBounds(
      southwest: const LatLng(-10, 170),
      northeast: const LatLng(10, -170),
    );
    final expanded = RoteiroMarkerClusterer.expand(bounds, 0.25);

    expect(
      RoteiroMarkerClusterer.contains(expanded, const LatLng(0, 179)),
      isTrue,
    );
    expect(
      RoteiroMarkerClusterer.contains(expanded, const LatLng(0, -166)),
      isTrue,
    );
    expect(
      RoteiroMarkerClusterer.contains(expanded, const LatLng(0, 0)),
      isFalse,
    );
  });
}
