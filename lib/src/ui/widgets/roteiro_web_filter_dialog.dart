import 'package:flutter/material.dart';

import '../../core/periodicity.dart';
import '../../core/roteiro_filter.dart';
import '../../core/visity_day.dart';
import '../theme/roteiro_web_colors.dart';
import '../theme/visity_day_ui.dart';
import 'roteiro_web_body.dart' show roteiroWebDays;
import 'roteiro_web_dialog.dart';

/// Filtro do Roteiro no Web: representante, dias de visita e frequência.
///
/// Trabalha num rascunho: só muda o roteiro em "Aplicar filtro"; cancelar
/// descarta. As opções de exibição (percurso, sequência, nome e sem
/// agendamento) ficam no painel lateral, em `RoteiroWebBody`.
class RoteiroWebFilterDialog extends StatefulWidget {
  const RoteiroWebFilterDialog({
    super.key,
    required this.filter,
    required this.onApply,
    this.agentSelector,
  });

  final RoteiroFilter filter;

  /// Aplica o filtro (ex.: `store.setFilter`). O diálogo espera terminar e
  /// fecha; se lançar, continua aberto mostrando o erro.
  final Future<void> Function(RoteiroFilter filter) onApply;

  /// Seletor de representante do app.
  final Widget? agentSelector;

  static Future<void> show(
    BuildContext context, {
    required RoteiroFilter filter,
    required Future<void> Function(RoteiroFilter filter) onApply,
    Widget? agentSelector,
  }) {
    return showDialog<void>(
      context: context,
      builder: (_) => RoteiroWebFilterDialog(
        filter: filter,
        onApply: onApply,
        agentSelector: agentSelector,
      ),
    );
  }

  @override
  State<RoteiroWebFilterDialog> createState() => _RoteiroWebFilterDialogState();
}

class _RoteiroWebFilterDialogState extends State<RoteiroWebFilterDialog> {
  late final Set<VisityDay> _days = {...widget.filter.days};
  late final Set<PeriodicityFilter> _periodicities = {
    ...widget.filter.periodicities,
  };
  bool _applying = false;
  bool _failed = false;

  void _toggle<T>(Set<T> values, T value) {
    setState(() {
      if (!values.remove(value)) values.add(value);
    });
  }

  Future<void> _apply() async {
    if (_applying) return;
    setState(() {
      _applying = true;
      _failed = false;
    });
    try {
      await widget.onApply(
        widget.filter.copyWith(
          days: {..._days},
          periodicities: {..._periodicities},
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } catch (error) {
      debugPrint('[roteiro] falha ao aplicar o filtro: $error');
      if (mounted) {
        setState(() {
          _applying = false;
          _failed = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    final scheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_applying,
      child: RoteiroWebDialog(
        icon: Icons.tune,
        title: 'Filtrar roteiro',
        subtitle: widget.agentSelector == null
            ? 'Escolha os dias e a frequência.'
            : 'Escolha o representante e, se quiser, os dias e a frequência.',
        alignment: Alignment.centerRight,
        width: 520,
        actions: Wrap(
          alignment: WrapAlignment.spaceBetween,
          runSpacing: 8,
          children: [
            TextButton(
              onPressed: _applying || (_days.isEmpty && _periodicities.isEmpty)
                  ? null
                  : () => setState(() {
                        _days.clear();
                        _periodicities.clear();
                      }),
              child: const Text('Limpar'),
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                  onPressed:
                      _applying ? null : () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(
                    foregroundColor: colors.textSecondary,
                  ),
                  child: const Text('Cancelar'),
                ),
                FilledButton(
                  onPressed: _applying ? null : _apply,
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: Text(_applying ? 'Carregando…' : 'Aplicar filtro'),
                ),
              ],
            ),
          ],
        ),
        child: AbsorbPointer(
          absorbing: _applying,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.agentSelector != null) ...[
                RoteiroWebField(
                  label: 'Representante',
                  child: widget.agentSelector!,
                ),
                const SizedBox(height: 18),
              ],
              RoteiroWebPair(
                first: RoteiroWebOptionGroup<VisityDay>(
                  title: 'Dias de visita',
                  icon: Icons.calendar_month_outlined,
                  items: roteiroWebDays,
                  labelOf: (day) => day.title,
                  colorOf: (day) => day.color,
                  selected: _days,
                  onTap: (day) => _toggle(_days, day),
                  multiple: true,
                ),
                second: RoteiroWebOptionGroup<PeriodicityFilter>(
                  title: 'Frequência',
                  icon: Icons.repeat,
                  items: PeriodicityFilter.values,
                  labelOf: (periodicity) => periodicity.label,
                  selected: _periodicities,
                  onTap: (periodicity) => _toggle(_periodicities, periodicity),
                  multiple: true,
                ),
              ),
              if (_failed) ...[
                const SizedBox(height: 12),
                Text(
                  'Não foi possível carregar o roteiro. Tente novamente.',
                  style: TextStyle(color: scheme.error),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
