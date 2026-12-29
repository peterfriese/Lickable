---
schema_version: 1
app_name: "RoastLog"
min_ios_version: "26.0"
platforms: ["ios", "ipados"]
targets_ipad: true
targets_iphone_duo: false
offline_posture: "offline-first"
---

# RoastLog — Product Charter

## Purpose & Audience
RoastLog is an offline-first specialty coffee brew journal and interactive pour-over timer for home baristas and coffee enthusiasts. It lets brewers log extraction parameters, search and compare recipes across methods, and brew hands-free with a step-by-step pour-over timer.

## Data & Connectivity Posture
- **Offline posture:** Offline-first local store (persisted on-device with realistic starter brews on first launch).
- **Sync visibility rule:** Quiet by default — never display network status banners or global offline badges.

## Core User Flows
1. **Brews Journal:** Browse, search (coffee, roaster, tasting notes), filter by method (`All`, `V60`, `Chemex`, `AeroPress`, `Espresso`), favorite, delete with confirmation, and view compact summary metrics.
2. **Brew Detail & Recipe Launch:** Inspect full extraction parameters (origin, roast level, grind, water temp, dose/yield/ratio, time, tasting notes), edit rating or favorite state, and launch the Brew Timer pre-loaded with that recipe.
3. **Interactive Pour-Over Brew Timer:** Run a live multi-stage pour-over timer with Bloom, First Pour, and Final Pour & Drawdown phases, preset switching (V60 Classic, Chemex 2-Cup, AeroPress Standard), live cumulative target water weight, and tactile transitions.
4. **Log New Brew:** Record a new brew in a modal sheet with live ratio calculation, interactive dismiss protection for unsaved edits, and instant insertion at the top of the journal.
