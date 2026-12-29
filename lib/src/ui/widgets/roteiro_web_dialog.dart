import 'package:flutter/material.dart';

import '../theme/roteiro_web_colors.dart';

/// Moldura dos diálogos do layout Web: ícone em destaque, título, legenda e
/// fechar à parte. O conteúdo rola; [actions] fica sempre visível.
class RoteiroWebDialog extends StatelessWidget {
  const RoteiroWebDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
    this.subtitle,
    this.subtitleIcon,
    this.actions,
    this.onClose,
    this.width = 560,
    this.alignment = Alignment.center,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final IconData? subtitleIcon;
  final Widget child;
  final Widget? actions;

  /// Sem ele o cabeçalho não mostra o botão de fechar.
  final VoidCallback? onClose;
  final double width;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    return Dialog(
      alignment: alignment,
      backgroundColor: colors.surface,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: width),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(colors),
              const SizedBox(height: 18),
              Flexible(child: SingleChildScrollView(child: child)),
              if (actions != null) ...[const SizedBox(height: 18), actions!],
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(RoteiroWebColors colors) {
    final text = subtitle ?? '';
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colors.primarySoft,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: colors.primary),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: colors.textPrimary,
                ),
              ),
              if (text.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    if (subtitleIcon != null) ...[
                      Icon(subtitleIcon, size: 15, color: colors.textSecondary),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        text,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (onClose != null) ...[
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Fechar',
            onPressed: onClose,
            style: IconButton.styleFrom(
              backgroundColor: colors.surfaceMuted,
              shape: const CircleBorder(),
            ),
            icon: Icon(Icons.close, size: 20, color: colors.textSecondary),
          ),
        ],
      ],
    );
  }
}

/// Rótulo acima do campo, no padrão dos diálogos do layout Web.
class RoteiroWebField extends StatelessWidget {
  const RoteiroWebField({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: RoteiroWebColors.of(context).textPrimary,
            ),
          ),
        ),
        child,
      ],
    );
  }
}

/// Grupo de opções (dias de visita ou frequência). Cada linha inteira é
/// clicável. Com [multiple] marca várias e mostra o contador; sem ele, é uma
/// escolha só.
class RoteiroWebOptionGroup<T> extends StatelessWidget {
  const RoteiroWebOptionGroup({
    super.key,
    required this.title,
    required this.icon,
    required this.items,
    required this.labelOf,
    required this.selected,
    required this.onTap,
    this.colorOf,
    this.multiple = false,
  });

  final String title;
  final IconData icon;
  final List<T> items;
  final String Function(T item) labelOf;
  final Set<T> selected;
  final ValueChanged<T> onTap;

  /// Bolinha colorida antes do nome (cor do pino do dia).
  final Color Function(T item)? colorOf;
  final bool multiple;

  @override
  Widget build(BuildContext context) {
    final colors = RoteiroWebColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.border),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: colors.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              if (multiple)
                Text(
                  selected.isEmpty
                      ? 'Todos'
                      : '${selected.length} de ${items.length}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color:
                        selected.isEmpty ? colors.textTertiary : colors.primary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Divider(height: 1, color: colors.border),
          const SizedBox(height: 4),
          for (final item in items) _row(colors, item),
        ],
      ),
    );
  }

  Widget _row(RoteiroWebColors colors, T item) {
    final checked = selected.contains(item);
    final icon = multiple
        ? (checked ? Icons.check_box : Icons.check_box_outline_blank)
        : (checked ? Icons.radio_button_checked : Icons.radio_button_off);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 1),
      child: Semantics(
        checked: checked,
        inMutuallyExclusiveGroup: !multiple,
        child: Material(
          color: checked ? colors.primarySoft : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: () => onTap(item),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: 26,
                    height: 26,
                    child: Icon(
                      icon,
                      size: 19,
                      color: checked ? colors.primary : colors.textTertiary,
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (colorOf != null) ...[
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: colorOf!(item),
                        shape: BoxShape.circle,
                        border: Border.all(
                          // O preto do sábado some no fundo escuro.
                          color:
                              colors.isDark ? Colors.white54 : Colors.black12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      labelOf(item),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: checked ? FontWeight.w600 : FontWeight.w400,
                        color: colors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Dois grupos lado a lado quando couber; empilhados quando não.
class RoteiroWebPair extends StatelessWidget {
  const RoteiroWebPair({super.key, required this.first, required this.second});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 360) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [first, const SizedBox(height: 12), second],
          );
        }
        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: first),
              const SizedBox(width: 12),
              Expanded(child: second),
            ],
          ),
        );
      },
    );
  }
}
