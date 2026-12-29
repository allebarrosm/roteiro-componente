import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:roteiro/roteiro.dart';

import '../support/fixtures.dart';

class _StreetView implements RoteiroStreetViewService {
  _StreetView(this.available);
  final bool available;
  int calls = 0;

  @override
  Future<RoteiroStreetViewResult> verify(LatLng coordinate) async {
    calls++;
    return RoteiroStreetViewResult(
        available: available, coordinate: coordinate);
  }
}

void main() {
  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Size size = const Size(1280, 800),
    Brightness brightness = Brightness.light,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFFF8C01),
            brightness: brightness,
          ),
        ),
        home: Scaffold(body: child),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Abre algo a partir de um botão, para haver uma rota por baixo.
  Widget opener(void Function(BuildContext context) open) => Builder(
        builder: (context) => TextButton(
          onPressed: () => open(context),
          child: const Text('abrir'),
        ),
      );

  Future<void> open(WidgetTester tester) async {
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  group('RoteiroWebBody', () {
    Widget body({
      bool isMap = true,
      int? total = 1234567,
      int? scheduled = 999,
      void Function(String, bool)? on,
    }) =>
        RoteiroWebBody(
          map: (_) => const Text('MAPA'),
          grid: (_) => const Text('GRADE'),
          isMap: isMap,
          onViewChanged: (v) => on?.call('view', v),
          total: total,
          scheduled: scheduled,
          showRoute: true,
          onShowRoute: (v) => on?.call('route', v),
          showSequence: false,
          onShowSequence: (v) => on?.call('sequence', v),
          showClients: true,
          onShowClients: (v) => on?.call('clients', v),
          noScheduling: false,
          onNoScheduling: (v) => on?.call('noScheduling', v),
        );

    testWidgets('mostra mapa, legenda e números', (tester) async {
      await pump(tester, body());
      expect(find.text('MAPA'), findsOneWidget);
      expect(find.text('GRADE'), findsNothing);
      expect(find.text('1.234.567'), findsOneWidget);
      expect(find.text('999'), findsOneWidget);
      for (final day in VisityDay.values) {
        expect(find.text(day.title), findsOneWidget);
      }
      expect(find.text('Cliente sem agendamento'), findsOneWidget);
    });

    testWidgets('na grade a legenda some; sem número mostra traço',
        (tester) async {
      await pump(
        tester,
        body(isMap: false, total: null, scheduled: null),
        brightness: Brightness.dark,
      );
      expect(find.text('GRADE'), findsOneWidget);
      expect(find.text('Segunda-feira'), findsNothing);
      expect(find.text('—'), findsNWidgets(2));
    });

    testWidgets('cada opção avisa só a própria mudança', (tester) async {
      final calls = <(String, bool)>[];
      await pump(tester, body(on: (name, v) => calls.add((name, v))));
      await tester.tap(find.text('Mapa'));
      await tester.tap(find.text('Grade'));
      await tester.tap(find.text('Percurso'));
      await tester.tap(find.text('Sequência'));
      await tester.tap(find.text('Nome do cliente'));
      await tester.tap(find.text('Sem agendamento'));
      expect(calls, [
        ('view', false),
        ('route', false),
        ('sequence', true),
        ('clients', false),
        ('noScheduling', true),
      ]);
    });
  });

  group('RoteiroWebFilterDialog', () {
    const initial = RoteiroFilter(
      days: {VisityDay.monday},
      noScheduling: false,
    );

    testWidgets('aplica o rascunho e mantém "sem agendamento"', (tester) async {
      RoteiroFilter? applied;
      final done = Completer<void>();
      await pump(
        tester,
        opener(
          (context) => RoteiroWebFilterDialog.show(
            context,
            filter: initial,
            onApply: (filter) {
              applied = filter;
              return done.future;
            },
          ),
        ),
      );
      await open(tester);
      expect(find.text('1 de 7'), findsOneWidget);
      expect(find.text('Todos'), findsOneWidget);

      await tester.tap(find.text('Terça-feira'));
      await tester.tap(find.text('Mensal'));
      await tester.pump();
      expect(find.text('2 de 7'), findsOneWidget);
      expect(find.text('1 de 5'), findsOneWidget);

      await tester.tap(find.text('Aplicar filtro'));
      await tester.pump();
      expect(find.text('Carregando…'), findsOneWidget);
      done.complete();
      await tester.pumpAndSettle();

      expect(find.byType(RoteiroWebFilterDialog), findsNothing);
      expect(applied!.days, {VisityDay.monday, VisityDay.tuesday});
      expect(applied!.periodicities, {PeriodicityFilter.monthly});
      expect(applied!.noScheduling, isFalse);
      expect(initial.days, {VisityDay.monday});
    });

    testWidgets('cancelar não aplica; falha mantém aberto', (tester) async {
      var calls = 0;
      await pump(
        tester,
        opener(
          (context) => RoteiroWebFilterDialog.show(
            context,
            filter: initial,
            onApply: (_) async {
              calls++;
              throw Exception('servidor');
            },
          ),
        ),
      );
      await open(tester);
      await tester.tap(find.text('Aplicar filtro'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.textContaining('Tente novamente'), findsOneWidget);

      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(calls, 1);
      expect(find.byType(RoteiroWebFilterDialog), findsNothing);
    });
  });

  group('RoteiroVisitDialog web', () {
    final visit = client(
      code: '1001',
      name: 'Mercado Boa Vista',
      day: VisityDay.monday,
      periodicity: Periodicity.weekly,
    );

    for (final size in const [Size(1280, 800), Size(360, 640)]) {
      testWidgets('edita e devolve a mudança em ${size.width}', (tester) async {
        RoteiroVisitChange? result;
        await pump(
          tester,
          opener((context) async {
            result = await RoteiroVisitDialog.show(
              context,
              visit,
              layout: RoteiroLayout.web,
              onDelete: () async => true,
              nextSequence: (day) => day == VisityDay.friday ? 7 : 1,
            );
          }),
          size: size,
        );
        await open(tester);
        expect(find.text('Cliente 1001'), findsOneWidget);

        await tester.ensureVisible(find.text('Sexta-feira'));
        await tester.tap(find.text('Sexta-feira'));
        await tester.ensureVisible(find.text('Quinzenal 2/4'));
        await tester.tap(find.text('Quinzenal 2/4'));
        await tester.pump();
        await tester.tap(find.text('Salvar alterações'));
        await tester.pumpAndSettle();

        expect(result!.day, VisityDay.friday);
        expect(result!.periodicity, PeriodicityFilter.lastWeek);
        expect(result!.visitOrder, 7);
      });
    }

    testWidgets('sequência tem a mesma altura da data base', (tester) async {
      await pump(
        tester,
        Theme(
          data: ThemeData(visualDensity: VisualDensity.compact),
          child: RoteiroVisitDialog(client: visit, layout: RoteiroLayout.web),
        ),
      );
      final container = find.descendant(
        of: find.byType(InputDecorator),
        matching: find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == '_BorderContainer',
        ),
      );
      expect(tester.getSize(container).height, closeTo(44, 1));
    });

    testWidgets('excluir pede confirmação e fecha sem mudança', (tester) async {
      var deletes = 0;
      var closed = false;
      RoteiroVisitChange? result;
      await pump(
        tester,
        opener((context) async {
          result = await RoteiroVisitDialog.show(
            context,
            visit,
            layout: RoteiroLayout.web,
            onDelete: () async {
              deletes++;
              return true;
            },
          );
          closed = true;
        }),
      );
      await open(tester);
      await tester.tap(find.text('Excluir agenda'));
      await tester.pumpAndSettle();
      expect(deletes, 0);
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(deletes, 1);
      expect(closed, isTrue);
      expect(result, isNull);
    });
  });

  group('RoteiroCoordinateCard', () {
    testWidgets('pede o endereço novo e depois a confirmação', (tester) async {
      String? address;
      var confirms = 0;
      final service = _StreetView(false);
      Widget card({required bool waiting}) => Center(
            child: RoteiroCoordinateCard(
              coordinate: const LatLng(-8, -34),
              streetViewService: service,
              details: const Text('Mercado'),
              address: 'Rua A, 1',
              awaitingConfirmation: waiting,
              onChangeAddress: (value) async => address = value,
              onConfirm: () async => confirms++,
            ),
          );

      await pump(tester, card(waiting: false));
      expect(find.textContaining('indisponível'), findsOneWidget);
      await tester.tap(find.text('Mudar coordenada'));
      await tester.pumpAndSettle();
      expect(find.text('Rua A, 1'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Rua B, 2');
      await tester.tap(find.text('Alterar'));
      await tester.pumpAndSettle();
      expect(address, 'Rua B, 2');

      await pump(tester, card(waiting: true));
      await tester.tap(find.text('Confirmar mudança'));
      await tester.pumpAndSettle();
      expect(confirms, 1);
      expect(service.calls, 1, reason: 'a mesma coordenada verifica uma vez');
    });

    testWidgets('miniatura abre o Street View, também no mapa estreito',
        (tester) async {
      var opened = 0;
      await pump(
        tester,
        Center(
          child: RoteiroCoordinateCard(
            coordinate: const LatLng(-8, -34),
            streetViewService: _StreetView(true),
            details: const Text('Mercado'),
            streetViewBuilder: (_, __) => const ColoredBox(color: Colors.blue),
            onStreetView: () => opened++,
          ),
        ),
        size: const Size(260, 500),
      );
      expect(find.text('Mudar coordenada'), findsNothing);
      await tester.tap(find.text('Street View'));
      expect(opened, 1);
    });
  });
}
