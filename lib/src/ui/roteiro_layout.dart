import 'package:flutter/foundation.dart' show kIsWeb;

/// Aparência dos widgets que têm uma versão para cada plataforma.
enum RoteiroLayout {
  mobile,

  /// Visual da tela de Roteiro do BackOffice.
  web;

  /// Layout padrão da plataforma em que o app roda.
  static RoteiroLayout get platform =>
      kIsWeb ? RoteiroLayout.web : RoteiroLayout.mobile;
}
