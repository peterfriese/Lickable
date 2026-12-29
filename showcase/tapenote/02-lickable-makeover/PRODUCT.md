---
schema_version: 1
app_name: "TapeNote"
min_ios_version: "26.0"
platforms: ["ios", "ipados"]
targets_ipad: true
targets_iphone_duo: false
offline_posture: "offline-first"
---

# TapeNote — Product Charter

## Purpose & Audience
TapeNote is a tactile field recorder and acoustic journal for sound designers, musicians, journalists, and curious listeners who capture real-world audio on the go. It pairs instant, distraction-free recording with precision waveform scrubbing, timestamped chapter markers, non-destructive trimming, and lightweight field notes.

## Data & Connectivity Posture
- **Offline posture:** `offline-first` — all recordings, waveforms, markers, and notes live locally on device by default.
- **Sync visibility rule:** Quiet by default. Never display persistent global "Offline Mode" pills or local-storage badges; surface connectivity state only if an explicit network action fails.

## Core User Flows
1. **Browse & Filter Archive:** Search across titles, locations, notes, and tags, filter by acoustic environment (Urban, Nature, Studio, Conversation), pin favorite tapes, and delete with full single-step Undo.
2. **Capture Live Field Tape:** Start recording immediately with live timecode and acoustic VU metering, pause/resume/reset, add optional title, location, environment, and field notes, and save directly into the library.
3. **Scrub, Annotate & Listen:** Open any recording to scrub its waveform, adjust playback speed (`0.75×`–`2×`), skip ±15 seconds, drop and jump between timestamped chapter markers, and review acoustic notes.
4. **Trim & Edit Metadata:** Trim start/end bounds with live waveform preview (automatically shifting surviving markers) and edit title, location, environment, tags, and field notes with unsaved-change protection.
