# Changelog

## Não lançado

- Carga do mapa por área visível + agrupamento por zoom
  (`RoteiroMarkerClusterer`): ao parar a câmera (`onCameraIdle`) só os pontos
  da tela (+25% de margem) vão para o mapa; abaixo do zoom 15, pontos próximos
  com o mesmo ícone (dia/periodicidade) aparecem uma vez só, com o próprio
  ícone e sem contador; o toque aproxima até abrir o grupo.
  Títulos flutuantes só para pontos abertos. Substitui o antigo "skip" por
  índice, que escondia pontos sem olhar a posição.
- `RoteiroMapController` aceita `clusterer` e `viewportMargin`; `updatedMarkers()` agora retorna `Future<void>`.
- Agrupamento por distância (raio `cellSize`) no lugar da grade fixa: uma
  cidade na divisa de duas células não vira dois montes de ícones.
- No máximo `maxIconsPerCell` (3) tipos de ícone por área, lado a lado
  (`iconSpacing`), priorizando os tipos com mais clientes; cliente sozinho na
  área aparece no lugar real, com título.
- Ícones comparados pelo conteúdo (asset/bytes), não pela instância: agrupa
  também quando o app cria um `BitmapDescriptor` novo por marcador
  (BackOffice).
- Marcadores arrastáveis ("Alterar coordenadas") nunca são agrupados; pontos
  isolados ficam por cima dos grupos.
- Numa área com vários tipos de ícone, o tipo com mais clientes fica
  exatamente sobre um cliente real (e por cima); os outros ficam ao lado, a
  `iconSpacing` (12 px, antes 26 px em anel). Grupos do litoral não aparecem
  mais no mar.
- `zoomToFit` ignora pontos muito distantes do conjunto
  (`RoteiroMarkerClusterer.withoutOutliers`), como atendimentos gravados com o
  GPS padrão do emulador (Califórnia); eles continuam no mapa.
- Example carrega `example/assets/dev/backoffice_sample.tsv` (fora do git)
  com 258 clientes reais e agendamentos variados.

## 0.2.0

- Edição opcional de pontos do roteiro: `editableVisits` + `onSaveVisit`,
  `RoteiroVisitChange`, `RoteiroVisitDialog` e ação de editar (lápis) no popup
  de detalhes do cliente.
- `RoteiroFilterPanel` com o layout dos apps (checkbox, dias com ícone,
  frequência, Limpar/Aplicar e slot opcional de representante).
- Street View nativo Android com o fork do Gestão (`flutter_street_view`),
  verificação na Street View Metadata API e fallback no Web para abrir o ponto
  no Google Maps. O plugin antigo do BackOffice não tem `namespace` e quebra
  no AGP 8.
- Testes de núcleo/store/edição/street view; 42 testes no total.

## 0.1.0

- PoC do componente de Roteiro compartilhado.
- Núcleo puro: `GeoPoint`, `VisityDay`, `Periodicity`, `RoteiroClient`,
  `RoteiroFilter`, `RoutePlanner`, `OsrmRouteService`.
- Mapa: `RoteiroMap`, `RoteiroMapController` (câmera, clustering, tipo de
  mapa, tela cheia) e overlay de botões/info window.
- Store MobX: marcadores, títulos flutuantes e polylines.
- Filtros, lista de clientes, card de detalhes e info window.
- Street View Web via `StreetViewPanorama` (JS interop) + adapter injetável
  para Android/iOS.
- Assets canônicos (dias, periodicidade, `map_style.txt`).
- 21 testes de núcleo/store e `example` Android/Web.
