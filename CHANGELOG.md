# Changelog

## 0.2.6 — 2026-12-29

- A miniatura do Street View no Web não captura mais os cliques: os links que
  o Google desenha no rodapé do panorama (logo, "Ver no Google Maps",
  "Informar um problema") abriam outra aba ao clicar na etiqueta "Street
  View". Com `showControls: false` o panorama fica sem eventos de ponteiro e
  o toque chega ao card, que abre o Street View do próprio mapa. Vale também
  para o card de alterar coordenada do Atendimento.
- O fallback do panorama não oferece mais link para o Google Maps.

## 0.2.5 — 2026-12-29

- `GoogleStreetViewService` procura o panorama a até 200 m do ponto (`radius`);
  antes valia o padrão da API, 50 m, e pinos longe da rua ficavam sem Street
  View.
- Falha na consulta (rede, cota, chave recusada) não vira mais "indisponível":
  o Street View tenta abrir no próprio ponto. Só `ZERO_RESULTS` e `NOT_FOUND`
  deixam indisponível.

## 0.2.4 — 2026-12-29

Visual da tela de Roteiro do BackOffice no layout Web. As cores vêm do
`ColorScheme` do app, então acompanham a skin e o modo escuro.

- `RoteiroWebBody`: a tela montada — mapa ou grade com cantos arredondados,
  legenda dos dias e painel lateral (Mapa/Grade, total e agendados, percurso,
  sequência, nome do cliente, sem agendamento). As peças também são públicas
  (`RoteiroWebLayout`, `RoteiroWebPanel`, `RoteiroWebDayLegend`...).
- `RoteiroMap(controls: RoteiroMapControls.pills)`: Satélite e Street View em
  pílulas com texto. O padrão continua sendo os botões redondos.
- `RoteiroWebFilterDialog`: representante, dias e frequência em rascunho, com
  contador do que está marcado.
- `RoteiroVisitDialog` ganha o layout Web, com dia e frequência abertos lado a
  lado. **É o padrão quando o app roda no navegador**; `layout:
  RoteiroLayout.mobile` mantém o anterior. O resultado e as validações são os
  mesmos.
- `RoteiroCoordinateCard`: miniatura do Street View, dados do cliente e o botão
  de mudar a coordenada.

## 0.2.3 — 2026-12-28

- Tela cheia do `RoteiroMap` ganha o botão "Sair da tela cheia", no mesmo
  lugar do botão de expandir, e fecha também com a tecla Esc. Antes não havia
  como voltar no Web sem recarregar a página.
- A tela cheia acompanha o mapa de origem: marcadores, títulos e cards
  alterados depois de expandir também aparecem nela.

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
- Todo ícone de grupo fica sobre um cliente real do próprio tipo (o mais
  perto da semente que fique a `iconSpacing`, 20 px, dos ícones já
  colocados), nunca numa posição calculada. Antes os tipos ficavam num anel
  de 26 px em volta da semente e, no litoral, caíam no mar. O tipo com mais
  clientes fica por cima.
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
