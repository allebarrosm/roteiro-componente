import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/periodicity.dart';
import '../../core/roteiro_client.dart';
import '../../core/roteiro_visit_change.dart';
import '../../core/visity_day.dart';
import '../roteiro_layout.dart';
import '../theme/roteiro_web_colors.dart';
import '../theme/visity_day_ui.dart';
import 'roteiro_web_body.dart' show roteiroWebDays;
import 'roteiro_web_dialog.dart';

/// Diálogo de edição de um ponto do roteiro.
///
/// Retorna [RoteiroVisitChange] via `Navigator.pop`; quem chamou decide se
/// persiste (`RoteiroStore.saveVisit`). A exclusão é delegada ao app via
/// [onDelete] para que ele chame a API e atualize o roteiro.
class RoteiroVisitDialog extends StatefulWidget {
  const RoteiroVisitDialog({
    super.key,
    required this.client,
    this.onDelete,
    this.nextSequence,
    this.layout,
  });

  final RoteiroClient client;

  /// Quando informado, mostra o botão "Excluir Agenda".
  final Future<bool> Function()? onDelete;

  /// Recalcula a sequência ao escolher data/dia/frequência, como o
  /// `getSeq` do BackOffice.
  final int Function(VisityDay day)? nextSequence;

  /// Aparência do diálogo. Nulo: a da plataforma ([RoteiroLayout.platform]).
  final RoteiroLayout? layout;

  static Future<RoteiroVisitChange?> show(
    BuildContext context,
    RoteiroClient client, {
    Future<bool> Function()? onDelete,
    int Function(VisityDay day)? nextSequence,
    RoteiroLayout? layout,
  }) {
    return showDialog<RoteiroVisitChange>(
      context: context,
      builder: (_) => RoteiroVisitDialog(
        client: client,
        onDelete: onDelete,
        nextSequence: nextSequence,
        layout: layout,
      ),
    );
  }

  @override
  State<RoteiroVisitDialog> createState() => _RoteiroVisitDialogState();
}

class _RoteiroVisitDialogState extends State<RoteiroVisitDialog> {
  late VisityDay? _day;
  late PeriodicityFilter? _periodicity;
  late final TextEditingController _sequence;
  DateTime? _dateBase;
  String? _error;
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    final initial = RoteiroVisitChange.fromClient(widget.client);
    _day = initial.day;
    _periodicity = initial.periodicity;
    _dateBase = initial.dateBase;
    _sequence = TextEditingController(
      text: '${initial.visitOrder > 0 ? initial.visitOrder : 1}',
    );
  }

  @override
  void dispose() {
    _sequence.dispose();
    super.dispose();
  }

  void _save() {
    final order = int.tryParse(_sequence.text.trim());
    if (_day == null || _periodicity == null || order == null || order <= 0) {
      setState(() {
        _error = 'Selecione o dia, a frequência e informe a sequência.';
      });
      return;
    }

    Navigator.of(context).pop(
      RoteiroVisitChange(
        client: widget.client,
        day: _day,
        periodicity: _periodicity,
        visitOrder: order,
        dateBase: _dateBase,
      ),
    );
  }

  void _applyNextSequence() {
    final resolver = widget.nextSequence;
    final day = _day;
    if (resolver == null || day == null) return;

    final value = resolver(day);
    if (value > 0) _sequence.text = '$value';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateBase ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (picked == null || !mounted) return;

    setState(() {
      _dateBase = picked;
      _day = VisityDay.fromWeekDay(picked.weekday);
      _applyNextSequence();
    });
  }

  Future<void> _pickDay() async {
    final selected = await showModalBottomSheet<VisityDay>(
      context: context,
      showDragHandle: true,
      backgroundColor: _sheetBackground(context),
      builder: (context) {
        final textColor = _sheetTextColor(context);
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final day in VisityDay.values)
                ListTile(
                  leading: Image.asset(day.iconAsset, width: 20, height: 20),
                  title: Text(
                    day.title,
                    style: TextStyle(color: textColor),
                  ),
                  iconColor: textColor,
                  trailing: _day == day
                      ? Icon(Icons.check,
                          color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(day),
                ),
            ],
          ),
        );
      },
    );

    if (selected != null && mounted) _selectDay(selected);
  }

  void _selectDay(VisityDay day) {
    setState(() {
      _day = day;
      _applyNextSequence();
    });
  }

  Future<void> _pickPeriodicity() async {
    final selected = await showModalBottomSheet<PeriodicityFilter>(
      context: context,
      showDragHandle: true,
      backgroundColor: _sheetBackground(context),
      builder: (context) {
        final textColor = _sheetTextColor(context);
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final periodicity in PeriodicityFilter.values)
                ListTile(
                  title: Text(
                    periodicity.label,
                    style: TextStyle(color: textColor),
                  ),
                  trailing: _periodicity == periodicity
                      ? Icon(Icons.check,
                          color: Theme.of(context).colorScheme.primary)
                      : null,
                  onTap: () => Navigator.of(context).pop(periodicity),
                ),
            ],
          ),
        );
      },
    );

    if (selected != null && mounted) {
      setState(() => _periodicity = selected);
    }
  }

  Future<void> _delete() async {
    final onDelete = widget.onDelete;
    if (onDelete == null || _deleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir agenda?'),
        content: const Text('A agenda deste cliente será removida.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _deleting = true);
    final deleted = await onDelete();
    if (!mounted) return;

    if (deleted) {
      Navigator.of(context).pop();
    } else {
      setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return switch (widget.layout ?? RoteiroLayout.platform) {
      RoteiroLayout.mobile => _buildMobile(context),
      RoteiroLayout.web => _buildWeb(context),
    };
  }

  /// Todas as opções abertas, sem os menus do mobile. Excluir fica à esquerda,
  /// em vermelho e discreto; salvar é a ação principal à direita.
  Widget _buildWeb(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    final scheme = Theme.of(context).colorScheme;
    final client = widget.client;
    final agent = [client.agentCode, client.representativeName]
        .where((value) => value != null && value.trim().isNotEmpty)
        .join(' · ');

    final date = RoteiroWebField(
      label: 'Data base',
      child: _webBox(
        colors,
        icon: Icons.calendar_today_outlined,
        text: _dateBase == null ? 'Selecionar' : _formatDate(_dateBase!),
        onTap: _pickDate,
      ),
    );
    final sequence = RoteiroWebField(
      label: 'Sequência',
      child: SizedBox(height: 44, child: _webSequence(colors)),
    );

    return RoteiroWebDialog(
      icon: Icons.storefront_outlined,
      title: 'Cliente ${client.personCode}',
      subtitle: [client.displayName, client.address]
          .where((value) => value.trim().isNotEmpty)
          .join(' · '),
      subtitleIcon: Icons.place_outlined,
      onClose: _deleting ? null : () => Navigator.of(context).pop(),
      actions: _webActions(colors, scheme),
      child: AbsorbPointer(
        absorbing: _deleting,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (agent.isNotEmpty) ...[
              RoteiroWebField(
                label: 'Representante',
                child: _webBox(
                  colors,
                  icon: Icons.person_outline,
                  text: agent,
                ),
              ),
              const SizedBox(height: 12),
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 5, child: date),
                const SizedBox(width: 12),
                Expanded(flex: 4, child: sequence),
              ],
            ),
            const SizedBox(height: 16),
            RoteiroWebPair(
              first: RoteiroWebOptionGroup<VisityDay>(
                title: 'Dia da visita',
                icon: Icons.calendar_month_outlined,
                items: roteiroWebDays,
                labelOf: (day) => day.title,
                colorOf: (day) => day.color,
                selected: {if (_day != null) _day!},
                onTap: _selectDay,
              ),
              second: RoteiroWebOptionGroup<PeriodicityFilter>(
                title: 'Frequência',
                icon: Icons.repeat,
                items: PeriodicityFilter.values,
                labelOf: (periodicity) => periodicity.label,
                selected: {if (_periodicity != null) _periodicity!},
                onTap: (value) => setState(() => _periodicity = value),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.nextSequence == null
                  ? 'Ao mudar a data base, o dia da visita é ajustado.'
                  : 'Ao mudar a data base, o dia da visita e a sequência '
                      'são ajustados.',
              style: TextStyle(fontSize: 12, color: colors.textTertiary),
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: scheme.error)),
            ],
            if (_deleting) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
          ],
        ),
      ),
    );
  }

  Widget _webActions(RoteiroWebColors colors, ColorScheme scheme) {
    const label = TextStyle(fontWeight: FontWeight.w600);
    const padding = EdgeInsets.symmetric(horizontal: 14, vertical: 14);

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      runAlignment: WrapAlignment.end,
      runSpacing: 8,
      children: [
        if (widget.onDelete != null)
          TextButton.icon(
            onPressed: _deleting ? null : _delete,
            style: TextButton.styleFrom(
              foregroundColor: scheme.error,
              padding: padding,
            ),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Excluir agenda', style: label),
          )
        else
          const SizedBox.shrink(),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            TextButton(
              onPressed: _deleting ? null : () => Navigator.of(context).pop(),
              style: TextButton.styleFrom(
                foregroundColor: colors.textSecondary,
                padding: padding,
              ),
              child: const Text('Cancelar'),
            ),
            FilledButton.icon(
              onPressed: _deleting ? null : _save,
              style: FilledButton.styleFrom(
                padding: padding,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.check, size: 18),
              label: const Text('Salvar alterações', style: label),
            ),
          ],
        ),
      ],
    );
  }

  Widget _webSequence(RoteiroWebColors colors) {
    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide(color: color, width: width),
        );

    // No navegador a densidade padrão é compacta e deixaria este campo mais
    // baixo que o da data, ao lado.
    return Theme(
      data: Theme.of(context).copyWith(visualDensity: VisualDensity.standard),
      child: TextField(
        controller: _sequence,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: TextStyle(fontSize: 14, color: colors.textPrimary),
        decoration: InputDecoration(
          isDense: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          prefixIcon: Icon(
            Icons.format_list_numbered,
            size: 18,
            color: colors.textTertiary,
          ),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 36, minHeight: 36),
          enabledBorder: border(colors.borderStrong),
          focusedBorder: border(colors.primary, 1.5),
        ),
      ),
    );
  }

  /// Caixa de 44 de altura. Sem [onTap] é só leitura, com fundo apagado.
  Widget _webBox(
    RoteiroWebColors colors, {
    required IconData icon,
    required String text,
    VoidCallback? onTap,
  }) {
    final readOnly = onTap == null;
    return Material(
      color: readOnly ? colors.surfaceMuted : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: readOnly ? colors.border : colors.borderStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Icon(icon, size: 18, color: colors.textTertiary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color:
                          readOnly ? colors.textSecondary : colors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMobile(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final textColor =
        theme.brightness == Brightness.dark ? Colors.white : Colors.black;

    return AlertDialog(
      backgroundColor: scheme.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      contentPadding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  tooltip: 'Fechar',
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: textColor),
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(
                    child: _summaryField(
                      label: 'Data base',
                      value: _dateBase == null
                          ? 'Selecionar'
                          : _formatDate(_dateBase!),
                      textColor: textColor,
                      onTap: _pickDate,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _sequence,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      style: TextStyle(color: textColor),
                      decoration: InputDecoration(
                        labelText: 'Sequência',
                        labelStyle: TextStyle(color: scheme.primary),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide(color: scheme.primary),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(6),
                          borderSide: BorderSide(
                            color: scheme.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _selectionRow(
                label: 'Dias visita',
                value: _day?.title,
                textColor: textColor,
                onTap: _pickDay,
              ),
              const SizedBox(height: 12),
              _selectionRow(
                label: 'Frequência',
                value: _periodicity?.label,
                textColor: textColor,
                onTap: _pickPeriodicity,
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: scheme.error),
                ),
              ],
              if (_deleting) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  if (widget.onDelete != null) ...[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _deleting ? null : _delete,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: scheme.primary,
                          side: BorderSide(color: scheme.primary),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: const Text('Excluir Agenda'),
                      ),
                    ),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: _deleting ? null : _save,
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Salvar Alterações'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryField({
    required String label,
    required String value,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(6),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: scheme.primary),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 8,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: scheme.primary),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide: BorderSide(color: scheme.primary, width: 1.5),
          ),
        ),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(color: textColor),
        ),
      ),
    );
  }

  Widget _selectionRow({
    required String label,
    String? value,
    required Color textColor,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Material(
      color: scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: textColor,
                  ),
                ),
              ),
              if ((value ?? '').isNotEmpty) ...[
                Flexible(
                  child: Text(
                    value!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: textColor,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Icon(Icons.chevron_right, color: textColor),
            ],
          ),
        ),
      ),
    );
  }

  Color _sheetBackground(BuildContext context) {
    return Theme.of(context).colorScheme.surface;
  }

  Color _sheetTextColor(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? Colors.white
        : Colors.black;
  }

  static String _formatDate(DateTime value) {
    final day = value.day.toString().padLeft(2, '0');
    final month = value.month.toString().padLeft(2, '0');
    return '$day/$month/${value.year}';
  }
}
