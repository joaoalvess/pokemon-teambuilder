# Pikalytics Pokemon Champions Route Notes

Observed on 2026-04-16.

This document is for a future LLM/engineer building a simplified mobile client with exactly two features:

- `Pokedex`
- `Top Teams`

Scope is limited to the Pikalytics `championstournaments` format only. Do not generalize this document to other formats unless the future implementation re-validates the routes.

## Integration Strategy

- Prefer direct client consumption for a personal/no-backend build.
- The observed routes do not require auth.
- The observed primary routes return `access-control-allow-origin: *`, so the app can call them directly as of the observation date.
- Prefer the AI markdown routes for `Pokedex`.
- Prefer the embedded `window.__TOPTEAMS_DATA__` payload for `Top Teams`.
- Treat the human HTML pages as deep-link/fallback routes, not primary data contracts.

## Stability and Risk

- The AI markdown routes are the most stable-looking surface currently exposed by Pikalytics for Champions.
- The `Top Teams` page is usable, but it is more brittle because the integration depends on HTML plus an embedded JS payload.
- Do not treat template-only fields in the HTML source as guaranteed public data.
- Do not assume the current HTML structure, script IDs, or payload field set will remain unchanged.

## Slug Rules

- Always derive Pokemon slugs from Pikalytics links.
- Never normalize forms manually.
- Preserve hyphenated slugs exactly as observed in Pikalytics URLs, for example:
  - `Rotom-Wash`
  - `Ninetales-Alola`
  - `Typhlosion-Hisui`
- Human-facing routes sometimes append `?l=en`. The AI detail routes do not require that query param.

## Primary Route 1: AI Pokedex Index

### Purpose

Primary route for the simplified `Pokedex` list.

### Method and URL

```http
GET https://www.pikalytics.com/ai/pokedex/championstournaments
```

### Auth

`none observed`

### Format / Content-Type

- `text/markdown; charset=utf-8`

### Headers worth knowing

- `content-type: text/markdown; charset=utf-8`
- `x-ai-optimized: true`
- `x-content-type: pokemon-format-index`
- `access-control-allow-origin: *`
- `cache-control: public, max-age=86400`
- `link: </llms-full.txt>; rel="describedby"; type="text/plain"`

### Path params / query params

- Path params: none
- Query params: none observed

### Observed response structure

- Markdown document
- `Format Information` section
- `Top 50 Pokemon by Usage` markdown table
- `Quick Access - Top 10`
- `FAQ`
- `User-Friendly Pages`

Observed hard limitation:

- This route currently exposes a top-50 list only, not a full Champions dex catalog.

### Recommended app schema

```ts
type PokedexListItem = {
  rank: number;
  pokemon: string;
  usagePercent: number;
  webPageUrl: string;
  aiDataUrl: string;
  pokemonSlug: string;
};

type PokedexIndexResponse = {
  format: "championstournaments";
  formatLabel: string;
  game: string;
  dataDate: string;
  items: PokedexListItem[];
};
```

### Example parse result

Parse the markdown table, not the prose.

```json
{
  "format": "championstournaments",
  "formatLabel": "Pokemon Champions VGC 2026 Tournament",
  "game": "Pokemon Scarlet Violet",
  "dataDate": "2026-03",
  "items": [
    {
      "rank": 1,
      "pokemon": "Incineroar",
      "usagePercent": 53.99,
      "webPageUrl": "https://www.pikalytics.com/pokedex/championstournaments/Incineroar",
      "aiDataUrl": "https://www.pikalytics.com/ai/pokedex/championstournaments/Incineroar",
      "pokemonSlug": "Incineroar"
    }
  ]
}
```

### Caching guidance

- Respect the observed route cache window: `max-age=86400`.
- A local app cache TTL of 24 hours is reasonable.
- This route is a good candidate for startup prefetch + disk cache.

### Failure behavior

- No param-specific failure case was observed because this is a static route.
- Treat non-200 responses as route failure.
- Treat content types other than markdown as unexpected.

### Known caveats

- Do not assume the list is a complete dex.
- Do not derive Pokemon slugs from names by custom normalization when the AI table already gives canonical links.
- Future implementations should preserve the exact slug from `webPageUrl` or `aiDataUrl`.

## Primary Route 2: AI Pokemon Detail

### Purpose

Primary route for a Pokemon detail page inside the simplified `Pokedex`.

### Method and URL

```http
GET https://www.pikalytics.com/ai/pokedex/championstournaments/{pokemonSlug}
```

Example:

```http
GET https://www.pikalytics.com/ai/pokedex/championstournaments/Incineroar
```

### Auth

`none observed`

### Format / Content-Type

- `text/markdown; charset=utf-8`

### Headers worth knowing

- `content-type: text/markdown; charset=utf-8`
- `x-ai-optimized: true`
- `x-content-type: pokemon-usage-statistics`
- `access-control-allow-origin: *`
- `cache-control: public, max-age=86400`
- `x-canonical: https://www.pikalytics.com/pokedex/championstournaments-1760/Incineroar`

### Path params / query params

- Path params:
  - `{pokemonSlug}`: exact Pikalytics slug
- Query params: none observed

Rules for `{pokemonSlug}`:

- Use the species slug exactly as exposed by Pikalytics.
- Preserve hyphenated forms.
- Do not invent or normalize slugs yourself.

### Observed response structure

- Title line
- `Quick Info`
- `Page Links`
- intro paragraph
- `Common Moves`
- `Common Abilities`
- `Common Items`
- `Common Teammates`
- `Featured Teams with {Pokemon}`
- `FAQ`
- base-stats markdown table
- `Additional Resources`

Observed quirk:

- The route to call remains `/ai/pokedex/championstournaments/{pokemonSlug}` even though the observed `x-canonical` header may point to `championstournaments-1760`.

### Recommended app schema

```ts
type PokemonDetailStat = {
  label: string;
  value: number;
};

type PokemonPercentEntry = {
  name: string;
  percent: number;
};

type PokemonFeaturedTeam = {
  teamNumber: number;
  author: string;
  record: string;
  eventId: string;
  pokemon: string[];
  featuredSetPokemon: string;
  ability?: string;
  item?: string;
  moves: string[];
};

type PokemonDetailResponse = {
  pokemonSlug: string;
  pokemonName: string;
  format: "championstournaments";
  formatLabel: string;
  game: string;
  dataDate: string;
  commonMoves: PokemonPercentEntry[];
  commonAbilities: PokemonPercentEntry[];
  commonItems: PokemonPercentEntry[];
  commonTeammates: PokemonPercentEntry[];
  featuredTeams: PokemonFeaturedTeam[];
  baseStats: PokemonDetailStat[];
};
```

### Example parse result

Treat section headings as anchors. Parse bullet lists and markdown tables directly.

```json
{
  "pokemonSlug": "Incineroar",
  "pokemonName": "Incineroar",
  "format": "championstournaments",
  "formatLabel": "Pokemon Champions VGC 2026 Tournament",
  "game": "Pokemon Scarlet Violet",
  "dataDate": "2026-03",
  "commonMoves": [
    { "name": "Fake Out", "percent": 98.951 },
    { "name": "Parting Shot", "percent": 96.065 },
    { "name": "Flare Blitz", "percent": 85.205 },
    { "name": "Throat Chop", "percent": 43.652 }
  ],
  "commonAbilities": [
    { "name": "Intimidate", "percent": 98.111 },
    { "name": "Blaze", "percent": 1.836 }
  ],
  "commonItems": [
    { "name": "Sitrus Berry", "percent": 55.981 },
    { "name": "Chople Berry", "percent": 15.845 },
    { "name": "Shuca Berry", "percent": 12.539 }
  ],
  "commonTeammates": [
    { "name": "Sinistcha", "percent": 38.93 },
    { "name": "Sneasler", "percent": 38.72 },
    { "name": "Garchomp", "percent": 36.831 }
  ],
  "baseStats": [
    { "label": "HP", "value": 95 },
    { "label": "Attack", "value": 115 },
    { "label": "Defense", "value": 90 },
    { "label": "Sp. Atk", "value": 80 },
    { "label": "Sp. Def", "value": 90 },
    { "label": "Speed", "value": 60 },
    { "label": "BST", "value": 530 }
  ]
}
```

### Caching guidance

- Respect the observed route cache window: `max-age=86400`.
- A local app cache TTL of 24 hours is reasonable.
- This route is a strong candidate for on-demand fetch + disk cache per slug.

### Failure behavior

- An invalid Pokemon slug currently returns:
  - `404`
  - `content-type: text/html; charset=utf-8`
- Treat non-markdown 404 responses as missing-detail results, not parseable content.

### Known caveats

- Featured teams are useful enrichment, but they should not be the core schema for the detail page.
- Some values can be missing. Example observed in FAQ text: no EV spread or nature data available.
- Current source quality can include odd strings from upstream content. Example observed: `Intimidaci` as a low-frequency ability variant in the markdown output.

## Primary Route 3: Top Teams

### Purpose

Primary route for the simplified `Top Teams` feature.

### Method and URL

```http
GET https://www.pikalytics.com/topteams/championstournaments
```

### Auth

`none observed`

### Format / Content-Type

- `text/html; charset=utf-8`

### Headers worth knowing

- `content-type: text/html; charset=utf-8`
- `access-control-allow-origin: *`

### Path params / query params

- Path params: none for this specific route
- Query params: none observed

### Observed response structure

Two usable data layers are present in the current response:

- SSR HTML cards for all teams
- embedded JS payload `window.__TOPTEAMS_DATA__`

Recommended extraction source:

- `window.__TOPTEAMS_DATA__`

Observed root fields:

- `format`
- `formatLabel`
- `teams`
- `tournamentLabels`

Observed per-team fields:

- `archetypes`
- `author`
- `authorId`
- `fullIndex`
- `link`
- `pokemon[]`
- `ranking`
- `spotlightClass`
- `record`
- `recordData.wins`
- `recordData.losses`
- `recordData.ties`
- `source`
- `tournamentId`
- `tournamentLabel`

Observed per-Pokemon preview fields inside `team.pokemon[]`:

- `championsSpriteKey`
- `item`
- `name`

Observed current team count:

- `200`

Current HTML fallback selectors:

- team cards: `.aggregated-team-entry.topteams-team-entry`
- filters: `.topteams-archetype-chip[data-archetype]`
- source links: `.topteams-source-link`
- preview sprites: `.topteams-pokemon-collage-image`

### Recommended app schema

```ts
type TeamPreviewPokemon = {
  name: string;
  item: string;
  championsSpriteKey?: string;
};

type TeamPreview = {
  ranking: number;
  author: string;
  authorId: string;
  record: string;
  recordData: {
    wins: number;
    losses: number;
    ties: number;
  };
  tournamentId: string;
  tournamentLabel: string;
  fullIndex: number;
  link: string;
  source: string;
  spotlightClass: string;
  archetypes: string[];
  pokemon: TeamPreviewPokemon[];
};

type TopTeamsResponse = {
  format: "championstournaments";
  formatLabel: string;
  teamCount: number;
  teams: TeamPreview[];
  tournamentLabels: Record<string, string>;
};
```

### Example parse result

Preferred extraction approach:

1. find the `<script>` assignment containing `window.__TOPTEAMS_DATA__ =`
2. extract the JSON object
3. `JSON.parse(...)`

Observed example from `teams[0]`:

```json
{
  "format": "championstournaments",
  "formatLabel": "Pokemon Champions VGC 2026 Tournament",
  "teamCount": 200,
  "teams": [
    {
      "archetypes": [],
      "author": "Benny V",
      "authorId": "ginger78",
      "fullIndex": 0,
      "link": "https://play.limitlesstcg.com/tournament/69d7114dc734cfa1af2b581d/player/ginger78/teamlist",
      "pokemon": [
        { "championsSpriteKey": "basculegion", "item": "Choice Scarf", "name": "Basculegion" },
        { "championsSpriteKey": "kingambit", "item": "Black Glasses", "name": "Kingambit" },
        { "championsSpriteKey": "rotom_heat", "item": "Leftovers", "name": "Rotom-Heat" },
        { "championsSpriteKey": "froslass_mega", "item": "Froslassite", "name": "Froslass" },
        { "championsSpriteKey": "sneasler", "item": "Focus Sash", "name": "Sneasler" },
        { "championsSpriteKey": "clefable", "item": "Sitrus Berry", "name": "Clefable" }
      ],
      "ranking": 1,
      "spotlightClass": "is-spotlight-gold",
      "record": "13 - 1 - 0",
      "recordData": { "losses": 1, "ties": 0, "wins": 13 },
      "source": "limitless",
      "tournamentId": "69d7114dc734cfa1af2b581d",
      "tournamentLabel": "Wide League SNR #84 $200 Prize"
    }
  ]
}
```

### Caching guidance

- No route-specific cache max-age was observed beyond standard HTML response behavior.
- Treat the page as moderately volatile.
- A short app cache TTL such as 6-24 hours is safer than a long-lived offline snapshot.

### Failure behavior

- An invalid format slug currently returns:
  - `404`
  - `content-type: text/html; charset=utf-8`
- If `window.__TOPTEAMS_DATA__` is missing, treat the payload as changed and fall back to SSR parsing or fail loudly.

### Known caveats

- The observed embedded payload contains preview data only.
- Full moves, abilities, types, tera data, and `item_us` are not exposed in the observed static payload.
- The current source includes Handlebars templates such as `topTeamsTeamDetailsTemplate` that reference richer fields:
  - `ability`
  - `item_us`
  - `moves`
  - `types`
  - `teraType`
- Do not assume those fields are obtainable from the current public static payload without browser execution or a separate source.
- Another LLM should not promise full team-set reconstruction from this route alone.

## Primary Route 4: Sprite Assets

### Purpose

Direct image assets for Champions sprite rendering in the mobile app.

### Method and URL

```http
GET https://www.pikalytics.com/images/championssprites/{spriteKey}.png
GET https://cdn.pikalytics.com/images/championssprites/{spriteKey}.png
```

Example:

```http
GET https://cdn.pikalytics.com/images/championssprites/incineroar.png
```

### Auth

`none observed`

### Format / Content-Type

- `image/png`

### Headers worth knowing

Observed site-relative route:

- `content-type: image/png`
- `access-control-allow-origin: *`
- `cache-control: public, max-age=1209600`

Observed CDN route:

- `content-type: image/png`
- `access-control-allow-origin: *`
- `cache-control: public, max-age=2592000`

### Path params / query params

- Path params:
  - `{spriteKey}` from `pokemon[].championsSpriteKey`
- Query params: none observed

### Observed response structure

- Binary PNG image

### Recommended app schema

```ts
type SpriteSource = {
  spriteKey: string;
  preferredUrl: string;
  fallbackUrl: string;
};
```

### Example parse result

```json
{
  "spriteKey": "incineroar",
  "preferredUrl": "https://cdn.pikalytics.com/images/championssprites/incineroar.png",
  "fallbackUrl": "https://www.pikalytics.com/images/championssprites/incineroar.png"
}
```

### Caching guidance

- Prefer the CDN URL as the primary image source.
- The observed CDN cache max-age is longer than the site-relative one.
- These routes are suitable for aggressive client image caching.

### Failure behavior

- An invalid sprite key currently returns:
  - `404`
  - `content-type: text/html; charset=utf-8`

### Known caveats

- `spriteKey` is not always the same as display name. Example observed values include underscore forms such as `rotom_heat` and mega forms such as `froslass_mega`.
- Always source sprite keys from current Pikalytics payloads or current HTML, not name normalization rules.

## Fallback / Reference Routes

These are useful as deep links or human-facing references, but they should not be the primary data contract for the app.

### Human Pokedex Index

```http
GET https://www.pikalytics.com/pokedex/championstournaments
```

Observed notes:

- HTML page
- contains Champions links and format markers such as `championstournaments-1760`
- contains links to detail pages
- useful as a deep link or human fallback

### Human Pokemon Detail

```http
GET https://www.pikalytics.com/pokedex/championstournaments/{pokemonSlug}
```

Observed notes:

- HTML page
- advertises the AI counterpart via:

```html
<link rel="alternate" type="text/markdown" href="https://www.pikalytics.com/ai/pokedex/championstournaments/Incineroar">
```

- useful as a deep link or human fallback

## What the Future LLM Should Not Assume

- No official public JSON API was found for Champions full team-set data.
- Do not assume the AI index covers more than top 50.
- Do not assume `topTeamsTeamDetailsTemplate` fields correspond to public static payload fields.
- Do not assume the human HTML pages are safer than the AI markdown pages for data extraction.
- Do not assume slug generation can be derived from display names without current Pikalytics links.
- Do not assume `championstournaments` and `championstournaments-1760` are interchangeable in every surface; use the observed route paths exactly.

## Recommended V1 Contract

- `Pokedex list`: `GET /ai/pokedex/championstournaments`
- `Pokemon detail`: `GET /ai/pokedex/championstournaments/{pokemonSlug}`
- `Top Teams list`: `GET /topteams/championstournaments` and parse `window.__TOPTEAMS_DATA__`
- `Top Teams detail`: preview-only
  - ranking
  - author
  - record
  - tournament
  - archetypes
  - 6 Pokemon names
  - held item per preview Pokemon
  - sprite key per preview Pokemon
  - source link to Limitless

Do not ship a v1 contract that promises complete move/ability/type reconstruction for every top team unless a new public data source is re-validated.

## Observed Error Behavior

- Invalid AI Pokemon slug:
  - `404`
  - `text/html; charset=utf-8`
- Invalid topteams format slug:
  - `404`
  - `text/html; charset=utf-8`
- Invalid sprite key:
  - `404`
  - `text/html; charset=utf-8`

The future implementation should gate parsing on both HTTP status and expected content type.

