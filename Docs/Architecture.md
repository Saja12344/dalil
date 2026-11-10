# نزلة — Architecture

Arabic-first iOS app for discovering places around Riyadh Metro stations.
This is not a navigation app and not a Darb replacement.

## Layers

```
App            SwiftUI scenes, navigation, dependency container
Features       Screens + ViewModels (MVVM)
Domain         Models, enums, ranking / walking / nearest-station logic
Data           Protocol implementations (Mock now → Firebase / Google later)
DesignSystem   Tokens, components, motion
```

ViewModels talk only to protocols. Mock services power the full product flow
without API keys. Real adapters (Firebase, Places, Routes, Maps) replace mocks
behind the same protocols.

## Why not straight-line for exits

Exit selection must use a walking route service. Geographic proximity can
point at an exit on the wrong side of a highway. If a station has no verified
exits in our database, the UI never claims an exit number.

## Secrets

API keys live in `Config/Secrets.xcconfig` (gitignored). Copy from
`Config/Secrets.xcconfig.example`. Sensitive Google calls go through Cloud Functions.

## Data sources (v1)

- Station names and line order: public Riyadh Metro line lists (Wikipedia / RCRC).
- Coordinates: OpenStreetMap where available; remaining stations marked approximate.
- Places: mock editorial + Google Places (later).
- Walking: mock grid router, then Google Routes API.
- Exits: only verified `StationExit` documents. None are invented.

Schematic map geometry is original (station order + interchange topology).
It is not a screenshot or copy of Darb / Qitar Al-Riyadh maps.
