/// Peças visuais do layout Web, as mesmas da tela de Monitoramento do
/// BackOffice: mapa com cantos arredondados, painel lateral com números e
/// opções, e a legenda embaixo do mapa. Só aparência: os dados e as ações
/// vêm de fora.
library;

import 'package:flutter/material.dart';

import '../theme/roteiro_web_colors.dart';

/// Moldura do mapa/grade: cantos arredondados e borda suave.
class RoteiroWebMapFrame extends StatelessWidget {
  final Widget child;
  const RoteiroWebMapFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: ClipRRect(borderRadius: BorderRadius.circular(14), child: child),
    );
  }
}

/// Esqueleto da tela: mapa (ou grade) à esquerda, legenda logo abaixo e o
/// painel lateral à direita.
class RoteiroWebLayout extends StatelessWidget {
  final Widget main;
  final Widget? legend;
  final Widget panel;
  const RoteiroWebLayout(
      {super.key, required this.main, required this.panel, this.legend});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(30, 8, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: RoteiroWebMapFrame(child: main)),
                if (legend != null) ...[
                  const SizedBox(height: 12),
                  legend!,
                ],
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(width: 232, child: panel),
        ],
      ),
    );
  }
}

/// Painel lateral branco. Os números rolam quando a tela é baixa; o
/// [footer] (opções do mapa) fica fixo embaixo, sempre visível.
class RoteiroWebPanel extends StatelessWidget {
  final List<Widget> items;
  final List<Widget> footer;
  const RoteiroWebPanel(
      {super.key, required this.items, this.footer = const []});

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: items,
              ),
            ),
          ),
          if (footer.isNotEmpty)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.border)),
              ),
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: footer,
              ),
            ),
        ],
      ),
    );
  }
}

/// Seletor de visualização "Mapa | Grade" (mostra qual está ativa, em vez
/// de um botão com o nome da outra).
class RoteiroWebViewToggle extends StatelessWidget {
  final bool isMap;
  final ValueChanged<bool> onChanged;
  const RoteiroWebViewToggle(
      {super.key, required this.isMap, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    return Container(
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: colors.surfaceMuted,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.border),
      ),
      child: Row(
        children: [
          _segment(
              colors, 'Mapa', Icons.map_outlined, isMap, () => onChanged(true)),
          _segment(colors, 'Grade', Icons.table_rows_outlined, !isMap,
              () => onChanged(false)),
        ],
      ),
    );
  }

  Widget _segment(RoteiroWebColors colors, String label, IconData icon,
      bool selected, VoidCallback onTap) {
    return Expanded(
      child: Material(
        color: selected ? colors.surface : Colors.transparent,
        elevation: selected ? 1 : 0,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: selected ? null : onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon,
                  size: 16,
                  color: selected ? colors.primary : colors.textSecondary),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected
                          ? colors.textPrimary
                          : colors.textSecondary)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grupo do painel com título pequeno em caixa alta.
class RoteiroWebSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const RoteiroWebSection(
      {super.key, required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 2, bottom: 6),
            child: Text(title.toUpperCase(),
                style: TextStyle(
                    fontSize: 11,
                    letterSpacing: 0.6,
                    fontWeight: FontWeight.w600,
                    color: colors.textTertiary)),
          ),
          ...children,
        ],
      ),
    );
  }
}

/// Linha de número: ícone colorido num círculo suave, rótulo e o valor à
/// direita. Sem valor mostra "—".
class RoteiroWebMetric extends StatelessWidget {
  final String label;
  final String? value;
  final IconData icon;
  final Color color;
  final bool highlight;
  const RoteiroWebMetric({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    final empty = value == null || value!.isEmpty || value == '-';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: highlight
          ? BoxDecoration(
              color: colors.primarySoft,
              borderRadius: BorderRadius.circular(8),
            )
          : null,
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: colors.textSecondary)),
          ),
          // Números muito grandes encolhem em vez de estourar o painel.
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                empty ? '—' : value!,
                style: TextStyle(
                  fontSize: highlight ? 18 : 15,
                  fontWeight: FontWeight.w700,
                  color: empty ? colors.textTertiary : colors.textPrimary,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Opção liga/desliga do painel (o que aparece no mapa).
class RoteiroWebOption extends StatelessWidget {
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;
  const RoteiroWebOption(
      {super.key,
      required this.label,
      required this.value,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 2, 0, 2),
        child: Row(
          children: [
            Expanded(
              child: Text(label,
                  style: TextStyle(fontSize: 13, color: colors.textPrimary)),
            ),
            Transform.scale(
              scale: 0.8,
              child: Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: Colors.white,
                activeTrackColor: colors.primary,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: colors.borderStrong,
                trackOutlineColor:
                    const WidgetStatePropertyAll(Colors.transparent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Barra da legenda embaixo do mapa: itens em pílulas que quebram de linha
/// quando não cabem.
class RoteiroWebLegend extends StatelessWidget {
  final List<Widget> items;
  const RoteiroWebLegend({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Wrap(spacing: 6, runSpacing: 6, children: items);
  }
}

/// Item da legenda. Com [onChanged] vira filtro: clicar mostra/esconde
/// esse tipo de pino no mapa (marcado = aparece).
class RoteiroWebLegendItem extends StatelessWidget {
  final String asset;
  final String label;
  final bool? selected;
  final ValueChanged<bool>? onChanged;
  const RoteiroWebLegendItem({
    super.key,
    required this.asset,
    required this.label,
    this.selected,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    final interactive = onChanged != null;
    final on = selected ?? true;
    final pill = AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: interactive && on ? colors.primarySoft : colors.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: interactive && on
              ? colors.primary.withValues(alpha: 0.45)
              : colors.border,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (interactive) ...[
            Icon(on ? Icons.check_circle : Icons.circle_outlined,
                size: 13, color: on ? colors.primary : colors.textTertiary),
            const SizedBox(width: 5),
          ],
          Opacity(
            opacity: on ? 1 : 0.4,
            // No modo escuro o pino preto (Sábado) sumia no fundo: um
            // círculo claro atrás do ícone mantém todos legíveis.
            child: colors.isDark
                ? Container(
                    width: 16,
                    height: 16,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE4E7EC),
                      shape: BoxShape.circle,
                    ),
                    child: Image.asset(asset, width: 11, height: 11),
                  )
                : Image.asset(asset, width: 12, height: 12),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: on ? colors.textPrimary : colors.textTertiary)),
          ),
        ],
      ),
    );
    if (!interactive) return pill;
    return Tooltip(
      message: on ? 'Ocultar no mapa' : 'Mostrar no mapa',
      waitDuration: const Duration(milliseconds: 500),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(onTap: () => onChanged!(!on), child: pill),
      ),
    );
  }
}

/// Botão em pílula sobre o mapa (Satélite, Street View).
class RoteiroWebMapPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback? onTap;
  final String? tooltip;
  const RoteiroWebMapPill({
    super.key,
    required this.label,
    required this.icon,
    this.active = false,
    this.onTap,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    final disabled = onTap == null;
    final fg = active
        ? colors.surface
        : disabled
            ? colors.textTertiary
            : colors.textPrimary;
    final pill = Material(
      color: active ? colors.textPrimary : colors.surface,
      elevation: 2,
      shadowColor: Colors.black26,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: fg),
              const SizedBox(width: 6),
              Text(label,
                  style: TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w500, color: fg)),
            ],
          ),
        ),
      ),
    );
    return tooltip == null ? pill : Tooltip(message: tooltip!, child: pill);
  }
}
