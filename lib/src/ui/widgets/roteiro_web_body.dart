import 'package:flutter/material.dart';

import '../../core/visity_day.dart';
import '../theme/roteiro_web_colors.dart';
import 'roteiro_web_panel.dart';

/// Dias na ordem da semana usada nas telas web (domingo primeiro).
const List<VisityDay> roteiroWebDays = [
  VisityDay.sunday,
  VisityDay.monday,
  VisityDay.tuesday,
  VisityDay.wednesday,
  VisityDay.thursday,
  VisityDay.friday,
  VisityDay.saturday,
];

/// Tela de Roteiro no Web: mapa (ou grade) com cantos arredondados, legenda
/// dos dias embaixo e painel lateral com números e opções.
///
/// Só composição e aparência: mapa, grade, valores e ações vêm do app, que
/// pode usar o `RoteiroStore` ou o store dele.
class RoteiroWebBody extends StatelessWidget {
  const RoteiroWebBody({
    super.key,
    required this.map,
    required this.grid,
    required this.isMap,
    required this.onViewChanged,
    required this.total,
    required this.scheduled,
    required this.showRoute,
    required this.onShowRoute,
    required this.showSequence,
    required this.onShowSequence,
    required this.showClients,
    required this.onShowClients,
    required this.noScheduling,
    required this.onNoScheduling,
  });

  /// Normalmente um `RoteiroMap` com `controls: RoteiroMapControls.pills`.
  final WidgetBuilder map;
  final WidgetBuilder grid;

  final bool isMap;
  final ValueChanged<bool> onViewChanged;

  /// Clientes do representante. Nulo (ainda carregando) mostra "—".
  final int? total;
  final int? scheduled;

  final bool showRoute;
  final ValueChanged<bool> onShowRoute;
  final bool showSequence;
  final ValueChanged<bool> onShowSequence;
  final bool showClients;
  final ValueChanged<bool> onShowClients;
  final bool noScheduling;
  final ValueChanged<bool> onNoScheduling;

  @override
  Widget build(BuildContext context) {
    return RoteiroWebLayout(
      main: isMap ? map(context) : grid(context),
      legend: isMap ? const RoteiroWebDayLegend() : null,
      panel: RoteiroWebPanel(
        items: [
          RoteiroWebViewToggle(isMap: isMap, onChanged: onViewChanged),
          RoteiroWebSection(
            title: 'Clientes',
            children: [
              RoteiroWebMetric(
                label: 'Total',
                value: _thousands(total),
                icon: Icons.storefront_outlined,
                color: RoteiroWebColors.of(context).primary,
                highlight: true,
              ),
              RoteiroWebMetric(
                label: 'Agendados',
                value: _thousands(scheduled),
                icon: Icons.event_available_outlined,
                color: Colors.green,
              ),
            ],
          ),
        ],
        footer: [
          RoteiroWebSection(
            title: 'Exibir no mapa',
            children: [
              RoteiroWebOption(
                label: 'Percurso',
                value: showRoute,
                onChanged: onShowRoute,
              ),
              RoteiroWebOption(
                label: 'Sequência',
                value: showSequence,
                onChanged: onShowSequence,
              ),
              RoteiroWebOption(
                label: 'Nome do cliente',
                value: showClients,
                onChanged: onShowClients,
              ),
              RoteiroWebOption(
                label: 'Sem agendamento',
                value: noScheduling,
                onChanged: onNoScheduling,
              ),
            ],
          ),
        ],
      ),
    );
  }

  static String? _thousands(int? value) => value?.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+$)'),
        (_) => '.',
      );
}

/// Legenda do Roteiro: cor do pino de cada dia de visita.
class RoteiroWebDayLegend extends StatelessWidget {
  const RoteiroWebDayLegend({super.key});

  @override
  Widget build(BuildContext context) {
    return RoteiroWebLegend(
      items: [
        for (final day in roteiroWebDays)
          RoteiroWebLegendItem(asset: day.iconAsset, label: day.title),
        const RoteiroWebLegendItem(
          asset: VisityDay.defaultIconAsset,
          label: 'Cliente sem agendamento',
        ),
      ],
    );
  }
}
