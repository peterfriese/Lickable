---
schema_version: 1
app_name: "Spindle"
min_ios_version: "26.0"
platforms: ["ios", "ipados"]
targets_ipad: true
targets_iphone_duo: false
offline_posture: "offline-first"
---

# Spindle — Product Charter

## Purpose & Audience
Spindle is a personal vinyl record library, crate organizer, and listening queue companion for analog music collectors. It pairs an artwork-forward collection catalog with pressing details, Side A / Side B tracklists, and a tactile "Now Spinning" listening session — completely offline and on-device.

## Data & Connectivity Posture
- **Offline posture:** Offline-first local store; all records, crates, spin counts, notes, and queue state live locally on device.
- **Sync visibility rule:** Quiet by default — never show persistent `Offline` banners or network badges anywhere in navigation bars or toolbars.

## Core User Flows
1. **Collection Library:** Browse the vinyl collection in an adaptive artwork-forward Grid or List view, search by album title, artist, label, or genre, and filter by crate (`All`, `Late Night Jazz`, `Ambient & Electronic`, `Indie Classics`, `Favorites`).
2. **Album Detail & Tracklist:** Inspect full procedural sleeve artwork, pressing metadata, spin count, personal listening notes, and Side A / Side B tracklists; trigger Play Now, Add to Queue, Favorite toggle, or confirmed deletion.
3. **Now Spinning & Listening Queue:** Control active playback from a persistent iOS 26 Liquid Glass floating accessory bar and tap to expand the full Now Spinning & Listening Queue sheet with progress, transport controls, and reorderable/clearable queue.
4. **Catalog New Record:** Add a new LP via a clean modal `Form` sheet with unsaved-changes dismiss protection and canonical top-bar Cancel/Save actions.
