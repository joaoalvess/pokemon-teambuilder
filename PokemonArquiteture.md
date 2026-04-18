# Pokemon Champions App Architecture

Baseado em inspeção real do Pikalytics em 2026-04-16 com `firecrawl` e nos contratos levantados em [pokemonApi.md](/Users/joaoalves/Developer/pokemonApi.md).

## Objetivo

Definir uma arquitetura moderna para um app iOS pessoal, focado em treino, com duas features:

- `Pokedex`
- `Top Teams`

O app deve ser:

- `client-only`
- sem backend próprio
- com SwiftUI moderno
- com libs que valem a pena aprender
- honesto com o contrato real do Pikalytics

## O Que Foi Validado

### `Pokedex`

- A home `https://www.pikalytics.com/` é útil para entender o visual e o apelo do produto, mas não é um contrato bom para o app.
- O contrato bom para dados do Champions continua sendo:
  - `GET /ai/pokedex/championstournaments`
  - `GET /ai/pokedex/championstournaments/{pokemonSlug}`
- O índice é markdown e hoje expõe `Top 50 Pokemon by Usage`.
- O detalhe é markdown e expõe:
  - `Quick Info`
  - `Common Moves`
  - `Common Abilities`
  - `Common Items`
  - `Common Teammates`
  - `Featured Teams`
  - `base stats`

### `Top Teams`

- `https://www.pikalytics.com/topteams/championstournaments` entrega HTML SSR utilizável.
- A página real contém o payload embutido:
  - `window.__TOPTEAMS_DATA__ = {...}`
- O payload contém `200` times e traz:
  - ranking
  - autor
  - record
  - tournament label
  - archetypes
  - source link
  - lista de 6 Pokémon
  - `championsSpriteKey`
  - item por Pokémon
- O HTML também contém templates Handlebars com campos mais ricos para modal detalhado, mas isso não deve ser tratado como contrato garantido de V1.

### Restrições Importantes

- `pokemonSlug` deve ser preservado exatamente como vem dos links do Pikalytics.
- `spriteKey` deve ser preservado exatamente como vem do payload.
- Não normalizar nomes manualmente.
- `Pokedex` é um nome de feature/UI. Não significa National Dex completo.
- `Top Teams` em V1 deve ser tratado como `preview-rich`, não como fonte garantida de reconstrução completa de sets.

## Decisão Arquitetural

### Arquitetura escolhida

Usar uma arquitetura `feature-first`, SwiftUI-native, com esta composição:

- `SwiftUI` para UI
- `Observation` para state
- `TabView + NavigationStack` para app shell
- `Screen Models` leves por tela
- `Client` por superfície remota
- `Parser layer` explícita
- `snapshot store` único em disco
- `URLSession` para rede

Fluxo principal:

`View -> ScreenModel -> Client -> Parser -> Domain Snapshot -> Snapshot Store`

Essa é a melhor arquitetura para esse projeto porque:

- a complexidade principal está no contrato remoto, não na UI
- existem duas superfícies de dados com naturezas diferentes
- `Top Teams` é mais frágil do que `Pokedex`
- o app é pequeno demais para justificar TCA ou Clean Architecture pesada
- ainda existe material suficiente para aprender Swift moderno de verdade

## Stack

### Foundation oficial

- `SwiftUI`
  - UI declarativa e integração natural com iOS.
- `Observation` (`@Observable`)
  - estado moderno para iOS 17+.
- `NavigationStack`
  - substitui `NavigationView`.
- `URLSession`
  - suficiente para GET simples com controle de status, headers e content type.
- `Swift Concurrency`
  - `async/await`, `Task`, `actor`.
- `OSLog`
  - logging estruturado.
- `Swift Testing`
  - framework moderno para testes unitários e de integração.

### Libs externas recomendadas

- `SwiftSoup`
  - para parse do HTML de `Top Teams` e fallback SSR.
  - resolve um problema real do projeto; não é dependency decorativa.

### Lib opcional para estudo

- `Nuke` + `NukeUI`
  - use se o objetivo explícito for aprender image pipeline, prefetch e cache agressivo de imagem.
  - não é obrigatória para V1.

### O que eu não usaria em V1

- `TCA`
  - ótimo framework, mas aqui aumentaria a complexidade mais do que resolveria problema.
- `SwiftData` como base da arquitetura
  - esse app é de leitura remota com TTL, não de modelagem relacional local.
- `Alamofire`
  - `URLSession` já cobre o caso.
- parser genérico de markdown pesado
  - o formato é limitado e controlado; um parser específico fica mais simples e mais confiável.

## Minimum Target

### Recomendação

- `iOS 17+`

Por quê:

- libera `Observation`
- simplifica o state flow
- mantém o projeto moderno sem cair em compatibilidade antiga desnecessária

Se o seu iPhone estiver em versão mais nova, melhor ainda. O ponto é não projetar V1 pensando em iOS legado.

## Organização do Projeto

### Projeto físico

Eu começaria com:

- `1 Xcode project`
- `1 app target`
- organização por pastas, não por múltiplos packages logo de saída

Isso reduz atrito enquanto você aprende a stack. Se o projeto crescer, aí faz sentido extrair `Core` e `Features` para Swift Packages locais.

### Estrutura sugerida

```text
PokemonChampions/
  App/
    PokemonChampionsApp.swift
    AppView.swift
    AppContainer.swift
    AppTab.swift
    AppRoute.swift

  Core/
    HTTP/
      HTTPClient.swift
      Endpoint.swift
      HTTPError.swift
      ResponseValidator.swift
    Cache/
      ParsedSnapshotStore.swift
      CacheEntry.swift
      CachePolicy.swift
    Logging/
      AppLogger.swift
    Parsing/
      Markdown/
        PokedexIndexMarkdownParser.swift
        PokemonDetailMarkdownParser.swift
      HTML/
        TopTeamsPayloadExtractor.swift
        TopTeamsSSRParser.swift
    Clients/
      PikalyticsAIClient.swift
      TopTeamsClient.swift
      ContractSentinel.swift
    Models/
      PokemonSlug.swift
      SpriteKey.swift
      ResourceState.swift
      SnapshotProvenance.swift
      PikalyticsFormat.swift

  Features/
    Pokedex/
      PokedexView.swift
      PokedexScreenModel.swift
      Models/
        PokedexEntry.swift
        PokedexSnapshot.swift
      Components/
        PokedexRow.swift
        PokedexHeader.swift
        UsageBadge.swift

    PokemonDetail/
      PokemonDetailView.swift
      PokemonDetailScreenModel.swift
      Models/
        PokemonDetail.swift
        PokemonPercentEntry.swift
        PokemonStat.swift
        FeaturedTeamSummary.swift
      Components/
        DetailHero.swift
        StatsSection.swift
        PercentListSection.swift
        FeaturedTeamsSection.swift

    TopTeams/
      TopTeamsView.swift
      TopTeamsScreenModel.swift
      Models/
        TeamPreview.swift
        TeamPreviewPokemon.swift
        TopTeamsSnapshot.swift
      Components/
        TopTeamsFilterBar.swift
        TeamCard.swift
        TeamDetailSheet.swift

  Shared/
    UI/
      AsyncPhaseView.swift
      EmptyStateView.swift
      ErrorStateView.swift
      PokemonSpriteView.swift

  Tests/
    ParserTests/
    ClientTests/
    CacheTests/
    FeatureTests/
    UITests/
```

## App Shell

### Estrutura

- `TabView` com duas tabs:
  - `Pokedex`
  - `Top Teams`
- `NavigationStack` separado por tab
- sheets centralizadas por enum para modais como detalhe de time

### Por que assim

- o app tem duas áreas independentes
- cada tab mantém seu histórico
- segue a recomendação moderna de SwiftUI
- combina com o guidance de `Build iOS Apps:swiftui-ui-patterns`

### Exemplo conceitual

```swift
TabView {
  NavigationStack(path: $pokedexPath) {
    PokedexView()
  }

  NavigationStack(path: $topTeamsPath) {
    TopTeamsView()
  }
}
```

## Dependency Graph

### O que usar

Um `AppContainer` criado na raiz com dependências compartilhadas:

- `HTTPClient`
- `ParsedSnapshotStore`
- `PikalyticsAIClient`
- `TopTeamsClient`
- `AppLogger`

### Como injetar

- `AppContainer` instalado no root via environment
- features recebem dependências por initializer na entrada da feature
- subviews recebem dados prontos, não serviços

### Por que assim

- aprende o modelo certo do SwiftUI moderno
- evita framework extra de DI
- evita singleton solto
- mantém o app testável

### Regra

- serviço compartilhado: environment/root
- estado de tela: `@State` com `@MainActor @Observable` screen model
- screen model não faz IO em `init`
- carregamento sempre via `.task` ou `.task(id:)`
- subview: dados simples por parâmetro

## State Management

### Padrão escolhido

Cada tela principal terá um `ScreenModel`:

- `PokedexScreenModel`
- `PokemonDetailScreenModel`
- `TopTeamsScreenModel`

Todos com `@MainActor @Observable`.

### Responsabilidades do ScreenModel

- coordenar loading e refresh
- expor `content`
- expor `isRefreshing`
- expor `lastUpdated`
- expor `isStale`
- expor `errorBanner`
- reagir a busca/filtro local
- disparar refresh
- transformar intenção da view em chamada de client

### Responsabilidades da View

- layout
- navegação
- binding de busca/filtro
- loading / error / empty / content states

### Modelo de estado recomendado

```swift
struct ResourceState<Value> {
  var content: Value?
  var isInitialLoading = false
  var isRefreshing = false
  var isStale = false
  var lastUpdated: Date?
  var errorBanner: DisplayableError?
}
```

Esse formato é melhor do que `LoadState<Value>` porque permite:

- mostrar snapshot antigo enquanto revalida
- manter conteúdo útil mesmo quando refresh falha
- distinguir primeiro carregamento de atualização incremental

### Por que isso é melhor do que MVVM clássico pesado

- o SwiftUI já resolve boa parte da sincronização de estado
- evita view models inchados com lógica que deveria morar em client/parser
- segue melhor a ergonomia do `Observation`
- respeita melhor o ciclo de vida recomendado pelo SwiftUI moderno

## Modelos de Domínio

### Tipos que devem existir

```swift
struct PokemonSlug: Hashable, Codable, Sendable {
  let rawValue: String
}

struct SpriteKey: Hashable, Codable, Sendable {
  let rawValue: String
}
```

Esses dois tipos são obrigatórios porque o contrato depende deles e você não deve tratar ambos como string livre.

### Pokedex

```swift
struct PokedexEntry: Identifiable, Codable, Sendable {
  let rank: Int
  let pokemonName: String
  let usagePercent: Double
  let webPageURL: URL
  let aiDataURL: URL
  let slug: PokemonSlug

  var id: PokemonSlug { slug }
}
```

### Pokemon detail

```swift
struct PokemonDetail: Codable, Sendable {
  let slug: PokemonSlug
  let pokemonName: String
  let formatLabel: String
  let game: String
  let dataDate: String
  let commonMoves: [PokemonPercentEntry]
  let commonAbilities: [PokemonPercentEntry]
  let commonItems: [PokemonPercentEntry]
  let commonTeammates: [PokemonPercentEntry]
  let featuredTeams: [FeaturedTeamSummary]
  let baseStats: [PokemonStat]
}
```

### Top Teams

```swift
struct TeamPreviewPokemon: Identifiable, Codable, Sendable {
  let name: String
  let item: String?
  let spriteKey: SpriteKey?

  var id: String { "\(name)-\(spriteKey?.rawValue ?? "none")" }
}

struct TeamPreview: Identifiable, Codable, Sendable {
  let ranking: Int
  let author: String
  let authorId: String
  let record: String
  let wins: Int
  let losses: Int
  let ties: Int
  let tournamentId: String
  let tournamentLabel: String
  let fullIndex: Int
  let sourceURL: URL
  let spotlightClass: String
  let archetypes: [String]
  let pokemon: [TeamPreviewPokemon]

  var id: String { "\(tournamentId)|\(authorId)|\(fullIndex)" }
}
```

### Observação importante

Em `Top Teams`, `item` deve ser `optional` no domínio. O payload embutido hoje traz item, mas o fallback SSR não garante isso.

Também é obrigatório ordenar por `ranking` no client. O payload atual não deve ser tratado como ordenação estável implícita.

## Networking

### Cliente base

Criar um `HTTPClient` próprio em cima de `URLSession`.

Responsabilidades:

- executar request
- validar `statusCode`
- validar `content-type`
- retornar `Data` + `HTTPURLResponse`
- mapear erros tipados

### Clients de produto

- `PikalyticsAIClient`
  - cuida de:
    - `pokedexIndex`
    - `pokemonDetail`
- `TopTeamsClient`
  - cuida de:
    - `topTeamsHTML`
    - extração do payload
    - fallback SSR
    - ordenação final por ranking

### Endpoint enum

```swift
enum Endpoint {
  case pokedexIndex
  case pokemonDetail(PokemonSlug)
  case topTeamsHTML
  case sprite(SpriteKey)
}
```

### Por que isso importa

- o app depende de superfícies diferentes
- cada superfície tem regra própria de parsing
- o doc já mostrou que erro real vem como `404 text/html`
- sem validação de content type você parseia lixo como se fosse sucesso
- dois clients fecham melhor com as duas superfícies remotas reais do que três repositories artificiais

## Parsing

Esse app pede uma camada de parser explícita. Isso não é detalhe; é parte central da arquitetura.

### Pokedex index parser

Arquivo:

- `PokedexIndexMarkdownParser.swift`

Estratégia:

- parser específico para a tabela `Top 50 Pokemon by Usage`
- extrair `rank`, `name`, `usage`, `webPage`, `aiData`
- derivar `slug` a partir da URL já presente
- validar sentinelas mínimas:
  - seção `Format Information`
  - tabela `Top 50 Pokemon by Usage`

### Pokemon detail parser

Arquivo:

- `PokemonDetailMarkdownParser.swift`

Estratégia:

- localizar headings relevantes
- parsear listas percentuais
- parsear tabela de base stats
- parsear featured teams como seção secundária
- validar sentinelas mínimas:
  - `Quick Info`
  - `Common Moves`
  - `Common Items`
  - `Common Teammates`

### Top Teams payload extractor

Arquivo:

- `TopTeamsPayloadExtractor.swift`

Estratégia:

- buscar `window.__TOPTEAMS_DATA__ =`
- extrair o JSON bruto com brace matching balanceado
- decodificar com `JSONDecoder`
- validar chaves raiz esperadas:
  - `format`
  - `formatLabel`
  - `teams`
  - `tournamentLabels`

### Top Teams SSR fallback parser

Arquivo:

- `TopTeamsSSRParser.swift`

Estratégia:

- usar `SwiftSoup`
- extrair:
  - ranking
  - author
  - tournamentLabel
  - sourceURL
  - lista de Pokémon via `img alt`
  - sprite key via `img src`
- se o payload sumir, o app continua funcional em modo degradado

### Proveniência e degradação

O domínio de `Top Teams` precisa carregar a origem do snapshot:

```swift
enum SnapshotProvenance: String, Codable, Sendable {
  case embeddedPayload
  case ssrFallback
}
```

`TopTeamsSnapshot` deve guardar:

- `provenance`
- `fetchedAt`
- `expiresAt`
- `isDegraded`

Assim a UI pode avisar quando está mostrando um resultado reduzido e o cache não mistura dados ricos com dados degradados como se fossem equivalentes.

### Sentinelas de contrato

Além dos fixtures, o parse deve endurecer:

- `content-type`
- `x-content-type` quando existir
- presença das chaves raiz esperadas
- hash ou snippet do payload bruto nos logs quando parse falhar
- falha explícita se o extractor do script não fechar braces corretamente

### Por que não usar parser genérico de markdown

- o contrato é pequeno e muito específico
- você quer previsibilidade
- parser sob medida fica mais fácil de testar
- fica melhor para aprender a modelar contrato real, não markdown arbitrário

## Cache

### Estratégia escolhida

Combinar:

- `URLCache` para transporte
- `ParsedSnapshotStore` próprio para snapshots parseados
- cache HTTP normal para sprites

### `ParsedSnapshotStore`

Implementar como `actor`.

Responsabilidades:

- salvar snapshot parseado em JSON
- salvar `expiresAt`
- invalidar por TTL
- salvar `fetchedAt`
- salvar `provenance`
- permitir leitura de snapshot expirado para exibição stale com refresh em background

### TTL sugerido

- `Pokedex index`: derivar do header HTTP quando disponível; fallback local de 24h
- `Pokemon detail`: derivar do header HTTP quando disponível; fallback local de 24h
- `Top Teams`: TTL local explícito de 6h
- `Sprites`: respeitar cache HTTP da própria CDN

### Por que não usar SwiftData em V1

- cache com TTL é melhor representado como snapshot expirável
- SwiftData ajudaria mais em favoritos, histórico local ou notas do usuário
- para leitura remota simples, um cache em disco com `Codable` é mais direto

## Images

### Recomendação para V1

Usar um wrapper pequeno sobre `AsyncImagePhase`.

### Como usar

- `PokemonSpriteView` encapsula placeholder, erro e sizing
- URL preferida:
  - `https://cdn.pikalytics.com/images/championssprites/{spriteKey}.png`
- fallback:
  - `https://www.pikalytics.com/images/championssprites/{spriteKey}.png`

### Quando subir para `Nuke`

Adicionar `Nuke` só se você quiser explicitamente aprender:

- prefetch
- pipeline customizado
- cache agressivo de imagem
- telemetria de imagem

Para V1, o risco principal do app é contrato upstream, não pipeline de sprite.

## Feature: `Pokedex`

### Função da feature

Entregar uma lista forte, rápida e agradável de usar para o meta do Champions.

### Tela principal

Responsabilidades:

- listar top 50
- mostrar rank
- mostrar usage
- mostrar sprite
- filtrar localmente por busca
- navegar para detalhe

### Busca

- busca local em memória
- não existe motivo para busca remota
- usar `.searchable`
- filtrar por `pokemonName`

### Detalhe

`PokemonDetailView` deve mostrar:

- hero com nome e sprite
- base stats
- common moves
- abilities
- items
- teammates
- featured teams em seção compacta
- link para página humana do Pikalytics

### Observação de UX

O nome da feature continua `Pokedex`, porque esse nome tem mais apelo. Mas o comportamento da lista deve ser apresentado como meta do formato, não como dex enciclopédico.

## Feature: `Top Teams`

### Função da feature

Entregar uma listagem visual forte de times campeões/competitivos do formato.

### Tela principal

Responsabilidades:

- carregar snapshot completo
- exibir cards
- suportar filtro por archetype
- suportar filtro textual por Pokémon
- abrir sheet com preview expandido
- exibir aviso visual quando os dados vierem de `ssrFallback`

### Filtros

Filtros locais:

- archetype chips
- busca por Pokémon presente no time

Como a página já expõe `200` times em um payload só, faz mais sentido baixar uma vez e filtrar localmente.

### Detalhe de time

V1 deve mostrar apenas o que é confiável:

- ranking
- autor
- record
- torneio
- archetypes
- 6 Pokémon
- item quando existir
- source link

Não prometer:

- moves completos garantidos
- ability garantida
- tera type garantido
- reconstrução total do set

### Modal vs push

Usar `sheet(item:)` para detalhe de time.

Por quê:

- visualmente combina com inspeção rápida
- evita empilhar navegação extra
- segue guideline moderna de enum/item-based presentation

## Error Handling

### Modelo

Usar `ResourceState<Value>`, não `LoadState<Value>`.

### Regras

- `CancellationError` não aparece para usuário
- erro de content type vira erro de contrato
- refresh falho não apaga conteúdo útil já carregado
- ausência de payload em `Top Teams` vira:
  - tentar SSR fallback
  - se falhar, erro explícito de `sourceChanged`

### Tipos de erro úteis

- `networkUnavailable`
- `invalidStatusCode`
- `unexpectedContentType`
- `parseFailed`
- `sourceChanged`
- `cacheMiss`

## Logging

### O que logar com `OSLog`

- endpoint chamado
- cache hit / miss
- tempo de parsing
- tamanho do payload
- fallback acionado
- source changed detectado

Isso ajuda muito num projeto de treino porque te ensina a inspecionar comportamento real sem encher a UI de debug.

## Testing

### Unit tests com `Swift Testing`

Prioridade máxima:

- parser do índice markdown
- parser do detalhe markdown
- extração do `window.__TOPTEAMS_DATA__`
- extractor com brace matching balanceado
- fallback SSR parser
- preservação de `slug`
- preservação de `spriteKey`
- regras de TTL
- proveniência do snapshot
- ordenação final por ranking
- validação de headers e chaves raiz

### Fixtures

Salvar fixtures estáveis de:

- `pikalytics-ai-pokedex-index.md`
- `pikalytics-ai-pokedex-incineroar.md`
- trecho do HTML de `Top Teams`
- trecho do payload embutido

### UI tests

Para UI automation, ainda vale `XCUITest`.

Casos mínimos:

- abrir app e ver tabs
- navegar de `Pokedex` para detalhe
- abrir `Top Teams`
- filtrar por archetype
- abrir sheet de time

## Estratégia de Implementação

### Fase 1

- app shell
- container
- HTTP client
- cache
- modelos base

### Fase 2

- parser do índice markdown
- `PokedexView`
- `PokemonDetailView`

### Fase 3

- extractor do payload embutido
- `TopTeamsView`
- filtros locais
- sheet de detalhe

### Fase 4

- opcionalmente trocar sprite wrapper por `Nuke`
- logging
- testes
- polish visual

## Alternativas Rejeitadas

### TCA

Não é a melhor primeira arquitetura aqui.

Motivo:

- as features não têm complexidade de reducer suficiente para pagar o custo
- o gargalo principal é contrato remoto e parsing
- você aprende mais Swift/iOS de base indo por SwiftUI nativo primeiro

### Clean Architecture completa

Também não vale em V1.

Motivo:

- excesso de protocolo e camada para duas features
- atrapalha velocidade
- tende a esconder o problema real em abstrações demais

### Backend próprio

Só faria sentido se:

- você quisesse consolidar contratos
- versionar snapshots
- controlar mudanças do upstream

Para app pessoal de treino, ainda não vale.

## Decisão Final

### Arquitetura final recomendada

- `SwiftUI`
- `Observation`
- `TabView + NavigationStack`
- `Screen Models`
- `PikalyticsAIClient`
- `TopTeamsClient`
- `Parser layer`
- `ParsedSnapshotStore`
- `URLSession`
- `SwiftSoup`
- `Swift Testing`
- `AsyncImagePhase` wrapper

## O Que Usar Em Cada Ponto E Por Quê

| Ponto | Usar | Por quê |
| --- | --- | --- |
| UI do app | `SwiftUI` | é a stack moderna do iOS e a melhor para aprender nativo hoje |
| navegação entre listas e detalhes | `NavigationStack` | é o padrão atual e substitui `NavigationView` |
| shell principal | `TabView` com 2 tabs | combina com duas features independentes |
| estado das telas | `@MainActor @Observable` screen models | simples, moderno e seguro para UI state |
| dependências compartilhadas | `AppContainer` no root | evita singleton e DI framework desnecessário |
| networking | `URLSession` | cobre o caso sem peso extra |
| política de dados do `Pokedex` | `PikalyticsAIClient` | duas rotas da mesma superfície ficam juntas |
| política de dados do `Top Teams` | `TopTeamsClient` | concentra payload extractor, fallback e ordenação |
| parse do `Pokedex` | parser markdown específico | contrato limitado, previsível e fácil de testar |
| parse do `Top Teams` | extrator do `window.__TOPTEAMS_DATA__` | é a fonte mais rica e confiável da página hoje |
| fallback de `Top Teams` | `SwiftSoup` no SSR HTML | mantém o app resiliente se o payload sumir |
| cache de dados | `ParsedSnapshotStore` em `actor` | guarda TTL, stale data e proveniência num lugar só |
| cache de imagens | `AsyncImagePhase` wrapper | é suficiente para V1 sem desviar foco da parte crítica |
| pipeline avançado de imagem | `Nuke` opcional | vale só se você quiser estudar imagem com mais profundidade |
| logs | `OSLog` | observabilidade boa sem gambiarra |
| testes de parser e client | `Swift Testing` | API moderna, expressiva e boa para projeto novo |
| UI tests | `XCUITest` | ainda é o caminho certo para automação de interface |
| persistência local rica | adiar `SwiftData` para V2 | V1 não precisa disso para funcionar bem |

## Resumo Prático

Se eu fosse implementar amanhã, eu começaria exatamente assim:

1. `SwiftUI + iOS 17+`
2. `AppContainer + TabView + NavigationStack`
3. `PikalyticsAIClient` com parser de índice + parser de detalhe
4. `TopTeamsClient` via payload extractor + SSR fallback + provenance
5. `PokemonSpriteView` com `AsyncImagePhase`
6. `ParsedSnapshotStore` com `actor`
7. `Swift Testing` cobrindo parser, sentinelas e cache

Essa arquitetura é moderna, enxuta, ensina as partes certas de Swift/iOS e respeita o contrato real do Pikalytics sem fingir que a fonte é mais estável do que ela realmente é.
