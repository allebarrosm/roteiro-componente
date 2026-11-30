import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:roteiro/core.dart';

void main() {
  const okBody = '{"routes":[{"geometry":{"coordinates":'
      '[[-46.6,-23.5],[-46.5,-23.4]]}}]}';

  test('mesma sequência de pontos chama o OSRM uma vez só', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response(okBody, 200);
    });
    // baseUrl próprio para não colidir com o cache de outros testes.
    final service =
        OsrmRouteService(baseUrl: 'https://osrm.test/a', client: client);
    final points = [const GeoPoint(-23.5, -46.6), const GeoPoint(-23.4, -46.5)];

    final first = await service.route(points);
    final second = await OsrmRouteService(
      baseUrl: 'https://osrm.test/a',
      client: client,
    ).route(points);

    expect(first, hasLength(2));
    expect(second, first);
    expect(calls, 1);
  });

  test('falha não fica no cache', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return calls == 1
          ? http.Response('erro', 500)
          : http.Response(okBody, 200);
    });
    final service =
        OsrmRouteService(baseUrl: 'https://osrm.test/b', client: client);
    final points = [const GeoPoint(-23.5, -46.6), const GeoPoint(-23.4, -46.5)];

    expect(await service.route(points), isEmpty);
    await Future<void>.delayed(Duration.zero);
    expect(await service.route(points), hasLength(2));
    expect(calls, 2);
  });
}
