import 'package:flutter/material.dart';

/// Cores do layout Web, tiradas do tema do app que hospeda o componente.
///
/// O BackOffice expõe a skin (easymart, dual) e o modo claro/escuro no
/// `ColorScheme`; lendo dali o componente acompanha os dois sem conhecer o
/// app. Só os neutros que o `ColorScheme` não tem ficam fixos aqui.
class RoteiroWebColors {
  const RoteiroWebColors({
    required this.isDark,
    required this.primary,
    required this.primarySoft,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
  });

  factory RoteiroWebColors.of(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    return RoteiroWebColors(
      isDark: dark,
      primary: scheme.primary,
      primarySoft: scheme.primaryContainer,
      surface: scheme.surface,
      surfaceMuted: dark ? const Color(0xFF1F232A) : const Color(0xFFF9FAFB),
      border: scheme.outlineVariant,
      borderStrong: scheme.outline,
      textPrimary: scheme.onSurface,
      textSecondary: scheme.onSurfaceVariant,
      textTertiary: dark ? const Color(0xFF7C8596) : const Color(0xFF98A2B3),
    );
  }

  final bool isDark;

  /// Cor de marca e o fundo suave dela (seleção, destaque).
  final Color primary;
  final Color primarySoft;

  final Color surface;
  final Color surfaceMuted;

  final Color border;
  final Color borderStrong;

  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
}
