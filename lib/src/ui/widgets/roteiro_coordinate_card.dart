import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../map/roteiro_street_view_request.dart';
import '../map/roteiro_street_view_service.dart';
import '../platform/street_view.dart';
import 'roteiro_web_dialog.dart';

/// Card do rodapé do mapa ao clicar num pino para alterar a coordenada:
/// miniatura do Street View, dados do cliente e o botão de mudar.
///
/// A largura acompanha o mapa (no máximo [maxWidth]); em mapas muito
/// estreitos a miniatura vai para cima dos dados.
class RoteiroCoordinateCard extends StatefulWidget {
  const RoteiroCoordinateCard({
    super.key,
    required this.coordinate,
    required this.streetViewService,
    this.details,
    this.address,
    this.awaitingConfirmation = false,
    this.onChangeAddress,
    this.onConfirm,
    this.onStreetView,
    this.onClose,
    this.streetViewBuilder,
    this.maxWidth = 480,
  });

  final LatLng coordinate;

  /// Diz se há panorama no ponto. Use o mesmo do `RoteiroMapController`.
  final RoteiroStreetViewService streetViewService;

  /// Dados do cliente. Sem eles o card mostra só o Street View.
  final Widget? details;

  /// Endereço atual, já preenchido ao pedir o novo.
  final String? address;

  /// O novo endereço já foi localizado e falta confirmar.
  final bool awaitingConfirmation;

  final Future<void> Function(String address)? onChangeAddress;
  final Future<void> Function()? onConfirm;

  /// Clique na miniatura: abre o panorama inteiro.
  final VoidCallback? onStreetView;
  final VoidCallback? onClose;
  final RoteiroStreetViewBuilder? streetViewBuilder;
  final double maxWidth;

  @override
  State<RoteiroCoordinateCard> createState() => _RoteiroCoordinateCardState();
}

class _RoteiroCoordinateCardState extends State<RoteiroCoordinateCard> {
  late Future<RoteiroStreetViewResult> _availability;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _verify();
  }

  @override
  void didUpdateWidget(covariant RoteiroCoordinateCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.coordinate != widget.coordinate) _verify();
  }

  void _verify() {
    _availability = widget.streetViewService.verify(widget.coordinate);
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _askAddress() async {
    final address = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _AddressDialog(initial: widget.address ?? ''),
    );
    if (address == null || !mounted) return;
    await _run(() => widget.onChangeAddress!(address));
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final hasDetails = widget.details != null;

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: widget.maxWidth),
      child: Material(
        color: scheme.surface,
        elevation: 8,
        shadowColor: Colors.black54,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _header(scheme, hasDetails),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    if (!hasDetails || width < 276) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _preview(scheme, const Size(double.infinity, 96)),
                          if (hasDetails) ...[
                            const SizedBox(height: 12),
                            _details(),
                          ],
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _preview(
                          scheme,
                          width < 396
                              ? const Size(112, 84)
                              : const Size(140, 100),
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: _details()),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(ColorScheme scheme, bool hasDetails) {
    return Row(
      children: [
        Icon(
          hasDetails ? Icons.edit_location_alt_outlined : Icons.streetview,
          size: 18,
          color: scheme.primary,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            hasDetails ? 'Alterar coordenada' : 'Street View',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ),
        if (widget.onClose != null)
          IconButton(
            tooltip: 'Fechar',
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.close, size: 20, color: scheme.onSurface),
            onPressed: widget.onClose,
          ),
      ],
    );
  }

  Widget _details() {
    final confirming = widget.awaitingConfirmation && widget.onConfirm != null;
    final canChange = confirming || widget.onChangeAddress != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        widget.details!,
        if (canChange) ...[
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: _busy
                  ? null
                  : confirming
                      ? () => _run(widget.onConfirm!)
                      : _askAddress,
              icon: Icon(
                confirming
                    ? Icons.check_rounded
                    : Icons.edit_location_alt_outlined,
                size: 18,
              ),
              label: Text(
                confirming ? 'Confirmar mudança' : 'Mudar coordenada',
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// Miniatura do panorama: carregando enquanto verifica e, sem panorama no
  /// ponto, um aviso no lugar do quadro vazio.
  Widget _preview(ColorScheme scheme, Size size) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: size.width,
        height: size.height,
        child: ColoredBox(
          color: scheme.surfaceContainerHighest,
          child: FutureBuilder<RoteiroStreetViewResult>(
            future: _availability,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              }
              final result = snapshot.data;
              if (result == null || !result.available) {
                return _unavailable(scheme);
              }
              return _panorama(result.coordinate ?? widget.coordinate);
            },
          ),
        ),
      ),
    );
  }

  Widget _unavailable(ColorScheme scheme) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.no_photography_outlined,
              size: 22,
              color: scheme.onSurfaceVariant,
            ),
            const SizedBox(height: 4),
            Text(
              'Street View\nindisponível neste ponto',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                height: 1.2,
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _panorama(LatLng point) {
    final builder = widget.streetViewBuilder ?? buildDefaultStreetView;
    return InkWell(
      onTap: widget.onStreetView,
      child: Stack(
        fit: StackFit.expand,
        children: [
          builder(
            context,
            RoteiroStreetViewRequest(
              latitude: point.latitude,
              longitude: point.longitude,
              showControls: false,
              onClose: () {},
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black.withValues(alpha: 0.6),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: const Row(
                children: [
                  Icon(
                    Icons.threesixty_outlined,
                    size: 16,
                    color: Colors.white,
                  ),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Street View',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddressDialog extends StatefulWidget {
  const _AddressDialog({required this.initial});

  final String initial;

  @override
  State<_AddressDialog> createState() => _AddressDialogState();
}

class _AddressDialogState extends State<_AddressDialog> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final value = _controller.text.trim();
    if (value.isNotEmpty) Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    return RoteiroWebDialog(
      icon: Icons.edit_location_alt_outlined,
      title: 'Novo endereço',
      onClose: () => Navigator.of(context).pop(),
      actions: Align(
        alignment: Alignment.centerRight,
        child: FilledButton(onPressed: _submit, child: const Text('Alterar')),
      ),
      child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: TextField(
          controller: _controller,
          autofocus: true,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            labelText: 'Endereço',
            hintText: 'Rua, número, bairro, cidade, estado, 00000-000',
          ),
        ),
      ),
    );
  }
}
