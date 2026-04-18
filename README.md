# pokemon-teambuilder

> Cliente iOS em SwiftUI para explorar o meta de Pokemon Champions via Pikalytics, com `Pokedex`, detalhe de Pokémon e `Top Teams`.

![Platform](https://img.shields.io/badge/platform-iOS%2026.4%2B-111111?style=flat-square)
![Swift](https://img.shields.io/badge/Swift-5.0-orange?style=flat-square)
![UI](https://img.shields.io/badge/UI-SwiftUI-0A84FF?style=flat-square)
![Tests](https://img.shields.io/badge/tests-Swift%20Testing-34C759?style=flat-square)
![License](https://img.shields.io/badge/license-MIT-lightgrey?style=flat-square)

## O que é

`pokemon-teambuilder` é um app iOS client-only para consultar dados do formato `championstournaments` do Pikalytics sem backend próprio.

O foco aqui não é clonar o site inteiro. O app trabalha com duas superfícies claras:

- `Pokedex`: lista dos Pokémon mais usados no formato e navegação para detalhe.
- `Top Teams`: ranking de times com busca local, filtros por archetype quando disponíveis e fallback honesto para SSR.

## O que já existe

- `Pokedex` com busca local e navegação para detalhe.
- Tela de detalhe com `Quick Info`, `Common Moves`, `Common Abilities`, `Common Items`, `Common Teammates` e `Featured Teams`.
- `Top Teams` com busca por Pokémon no time.
- Filtros por archetype quando o payload embutido do Pikalytics está disponível.
- `sheet` de detalhe do time.
- Cache local de snapshots com stale-first loading.
- Provenance explícita para diferenciar `embeddedPayload` de `ssrFallback`.
- Testes com `Swift Testing` cobrindo client, parser, cache e screen models.

## Stack

- `SwiftUI`
- `Observation`
- `Swift Concurrency`
- `Swift Testing`
- `SwiftSoup`
- `OSLog`

## Como os dados entram no app

- `Pokedex` usa as rotas AI markdown do Pikalytics.
- `Top Teams` prefere `window.__TOPTEAMS_DATA__`.
- Quando o payload embutido falha ou some, o app cai para parse SSR e expõe isso na UI.
- Tudo passa por um snapshot store local para stale cache e refresh em background.

```mermaid
flowchart LR
    A["SwiftUI View"] --> B["ScreenModel"]
    B --> C["Product Client"]
    C --> D["Parser"]
    D --> E["Domain Snapshot"]
    E --> F["ParsedSnapshotStore"]
    F --> B
```

## Estrutura

```text
PokemonChampions/
├── App/
├── Core/
│   ├── Cache/
│   ├── Clients/
│   ├── HTTP/
│   ├── Logging/
│   ├── Models/
│   └── Parsing/
├── Features/
│   ├── Pokedex/
│   ├── PokemonDetail/
│   └── TopTeams/
└── Shared/

PokemonChampionsTests/
├── Core/
├── Features/
├── Fixtures/
└── Helpers/
```

## Rodando localmente

### Xcode

1. Abra `PokemonChampions.xcodeproj`.
2. Selecione o scheme `PokemonChampions`.
3. Rode em um simulador iOS compatível.

### CLI

Build:

```bash
xcodebuild -project PokemonChampions.xcodeproj \
  -scheme PokemonChampions \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  build
```

Testes:

```bash
xcodebuild -project PokemonChampions.xcodeproj \
  -scheme PokemonChampions \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  test
```

## Notas importantes

- O projeto atual está com `IPHONEOS_DEPLOYMENT_TARGET = 26.4`.
- O app é `client-only`; não existe backend nesse repo.
- O contrato de `Top Teams` é mais frágil que o de `Pokedex`.
- Slugs e sprite keys devem ser preservados exatamente como vêm do Pikalytics.
- Este projeto não é afiliado ao Pikalytics, Pokémon ou Nintendo.

## Docs do repo

- [PokemonArquiteture.md](./PokemonArquiteture.md): decisão arquitetural, fluxo de dados, organização e fases.
- [pokemonApi.md](./pokemonApi.md): contratos observados, riscos e shape esperado das rotas.

## Estado atual do produto

Hoje o app entrega um fluxo bem fechado para estudar o meta:

1. abrir a `Pokedex`
2. buscar um Pokémon
3. entrar no detalhe
4. comparar com `Top Teams`
5. abrir o detalhe de um time e navegar pelo contexto do meta

## Licença

MIT. Veja [LICENSE](./LICENSE).
