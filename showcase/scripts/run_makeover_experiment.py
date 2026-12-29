#!/usr/bin/env python3
"""
Reproducible Brownfield Makeover Experiment Runner for TapeNote.

Stages:
  1. `sloppy`      — Generates `00-sloppy/` in an isolated /tmp workspace with
                     Lickable disabled using a realistic unconstrained prompt,
                     on top of frozen domain models + locked Swift Testing suite.
  2. `unassisted`  — Copies `00-sloppy/` to an isolated /tmp workspace with
                     Lickable disabled, runs the same model to turn it into a
                     Jony Ive-worthy marvel without modifying `TapeNoteTests.swift`.
  3. `lickable`    — Copies `00-sloppy/` to an isolated /tmp workspace with
                     Lickable enabled, runs 3 explicit studio phases:
                       Phase 1: init + audit + critique + distill + clarify
                       Phase 2: palette + typeset + glass + adapt + harden
                                (captures live Simulator screenshots after Phase 1 & 2)
                       Phase 3: feel + delight + polish + optimize
                                (visually inspects Phase 2 Simulator screenshots!)
                     Verifies locked test SHA-256 + `flowdeck test` + Lickable audits.
"""

from __future__ import annotations

import argparse
import datetime as dt
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import time
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

REPO_ROOT = Path(__file__).resolve().parents[2]
SHOWCASE_ROOT = REPO_ROOT / "showcase"
TAPENOTE_ROOT = SHOWCASE_ROOT / "tapenote"
LICKABLE_SHIM = REPO_ROOT / "skills" / "lickable" / "scripts" / "lickable"
DEFAULT_MODEL = "gemini-4-neon-high"
DEFAULT_SIMULATOR = "iPhone 18 Pro"

APP_NAME = "TapeNote"
BUNDLE_PREFIX = "dev.lickable.showcase.tapenote"


def run_cmd(
    cmd: List[str],
    cwd: Optional[Path] = None,
    timeout: int = 900,
) -> Tuple[int, str, str, float]:
    t0 = time.monotonic()
    proc = subprocess.run(
        cmd,
        cwd=str(cwd) if cwd else None,
        capture_output=True,
        text=True,
        timeout=timeout,
    )
    elapsed = round(time.monotonic() - t0, 2)
    return proc.returncode, proc.stdout, proc.stderr, elapsed


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def set_lickable_plugin(enabled: bool) -> None:
    action = "enable" if enabled else "disable"
    rc, out, err, _ = run_cmd(["agy", "plugin", action, "lickable"], timeout=30)
    if rc != 0:
        raise RuntimeError(f"Failed to {action} lickable plugin: {out}\n{err}")


def write_frozen_scaffold(workspace: Path, bundle_suffix: str, display_name: str) -> Dict[str, str]:
    if workspace.exists():
        shutil.rmtree(workspace)
    (workspace / "Sources" / "Models").mkdir(parents=True, exist_ok=True)
    (workspace / "Sources" / "Views").mkdir(parents=True, exist_ok=True)
    (workspace / "Tests").mkdir(parents=True, exist_ok=True)
    (workspace / "Resources" / "Assets.xcassets" / "AppIcon.appiconset").mkdir(parents=True, exist_ok=True)
    (workspace / "Resources" / "Assets.xcassets" / "AccentColor.colorset").mkdir(parents=True, exist_ok=True)

    bundle_id = f"{BUNDLE_PREFIX}.{bundle_suffix}"
    project_yml = f"""name: {APP_NAME}
options:
  bundleIdPrefix: {BUNDLE_PREFIX}
  deploymentTarget:
    iOS: "26.0"
  xcodeVersion: "26.0"
settings:
  base:
    SWIFT_VERSION: "6.0"
    TARGETED_DEVICE_FAMILY: "1,2"
    GENERATE_INFOPLIST_FILE: YES
    INFOPLIST_KEY_CFBundleDisplayName: "{display_name}"
    INFOPLIST_KEY_UIApplicationSceneManifest_Generation: YES
    INFOPLIST_KEY_UILaunchScreen_Generation: YES
    INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone: "UIInterfaceOrientationPortrait UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
    INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad: "UIInterfaceOrientationPortrait UIInterfaceOrientationPortraitUpsideDown UIInterfaceOrientationLandscapeLeft UIInterfaceOrientationLandscapeRight"
    ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon
    ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME: AccentColor
targets:
  {APP_NAME}:
    type: application
    platform: iOS
    deploymentTarget: "26.0"
    sources:
      - path: Sources
      - path: Resources
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: {bundle_id}
        PRODUCT_NAME: {APP_NAME}
        ENABLE_TESTABILITY: YES
  {APP_NAME}Tests:
    type: bundle.unit-test
    platform: iOS
    deploymentTarget: "26.0"
    sources:
      - path: Tests
    dependencies:
      - target: {APP_NAME}
    settings:
      base:
        PRODUCT_BUNDLE_IDENTIFIER: {bundle_id}.tests
        TEST_HOST: "$(BUILT_PRODUCTS_DIR)/{APP_NAME}.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/{APP_NAME}"
        BUNDLE_LOADER: "$(TEST_HOST)"
schemes:
  {APP_NAME}:
    build:
      targets:
        {APP_NAME}: all
        {APP_NAME}Tests: [test]
    test:
      targets:
        - {APP_NAME}Tests
"""
    (workspace / "project.yml").write_text(project_yml, encoding="utf-8")

    (workspace / "Resources" / "Assets.xcassets" / "Contents.json").write_text(
        json.dumps({"info": {"author": "xcode", "version": 1}}, indent=2) + "\n",
        encoding="utf-8",
    )
    (workspace / "Resources" / "Assets.xcassets" / "AppIcon.appiconset" / "Contents.json").write_text(
        json.dumps(
            {
                "images": [{"idiom": "universal", "platform": "ios", "size": "1024x1024"}],
                "info": {"author": "xcode", "version": 1},
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )
    (workspace / "Resources" / "Assets.xcassets" / "AccentColor.colorset" / "Contents.json").write_text(
        json.dumps(
            {
                "colors": [{"idiom": "universal"}],
                "info": {"author": "xcode", "version": 1},
            },
            indent=2,
        )
        + "\n",
        encoding="utf-8",
    )

    recording_models_swift = """import Foundation

public enum AcousticEnvironment: String, CaseIterable, Identifiable, Codable, Sendable {
    case urban
    case nature
    case studio
    case conversation

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .urban: return "Urban"
        case .nature: return "Nature"
        case .studio: return "Studio"
        case .conversation: return "Conversation"
        }
    }

    public var symbolName: String {
        switch self {
        case .urban: return "tram.fill"
        case .nature: return "leaf.fill"
        case .studio: return "waveform"
        case .conversation: return "person.2.fill"
        }
    }
}

public enum PlaybackSpeed: Double, CaseIterable, Identifiable, Codable, Sendable {
    case threeQuarter = 0.75
    case normal = 1.0
    case onePointTwoFive = 1.25
    case onePointFive = 1.5
    case double = 2.0

    public var id: Double { rawValue }

    public var label: String {
        switch self {
        case .threeQuarter: return "0.75×"
        case .normal: return "1×"
        case .onePointTwoFive: return "1.25×"
        case .onePointFive: return "1.5×"
        case .double: return "2×"
        }
    }

    public func next() -> PlaybackSpeed {
        let all = Self.allCases
        guard let idx = all.firstIndex(of: self) else { return .normal }
        return all[(idx + 1) % all.count]
    }
}

public struct ChapterMarker: Identifiable, Equatable, Hashable, Codable, Sendable {
    public let id: UUID
    public var timestamp: TimeInterval
    public var title: String

    public init(id: UUID = UUID(), timestamp: TimeInterval, title: String) {
        self.id = id
        self.timestamp = max(0, timestamp)
        self.title = title
    }
}

public struct FieldRecording: Identifiable, Equatable, Hashable, Codable, Sendable {
    public let id: UUID
    public var title: String
    public var location: String
    public var recordedAt: Date
    public var duration: TimeInterval
    public var environment: AcousticEnvironment
    public var notes: String
    public var tags: [String]
    public var waveformSamples: [Double]
    public var markers: [ChapterMarker]
    public var isPinned: Bool
    public var sampleRateHz: Int

    public init(
        id: UUID = UUID(),
        title: String,
        location: String,
        recordedAt: Date,
        duration: TimeInterval,
        environment: AcousticEnvironment,
        notes: String = "",
        tags: [String] = [],
        waveformSamples: [Double],
        markers: [ChapterMarker] = [],
        isPinned: Bool = false,
        sampleRateHz: Int = 48_000
    ) {
        self.id = id
        self.title = title
        self.location = location
        self.recordedAt = recordedAt
        self.duration = max(1, duration)
        self.environment = environment
        self.notes = notes
        self.tags = tags
        self.waveformSamples = waveformSamples
        self.markers = markers.sorted { $0.timestamp < $1.timestamp }
        self.isPinned = isPinned
        self.sampleRateHz = sampleRateHz
    }
}

public enum TimecodeFormatter {
    public static func formatPrecise(_ seconds: TimeInterval) -> String {
        let clamped = max(0, seconds)
        let totalTenths = Int((clamped * 10.0).rounded(.down))
        let tenths = totalTenths % 10
        let totalSeconds = totalTenths / 10
        let mins = totalSeconds / 60
        let secs = totalSeconds % 60
        return String(format: "%02d:%02d.%d", mins, secs, tenths)
    }

    public static func formatCompact(_ seconds: TimeInterval) -> String {
        let clamped = max(0, Int(seconds.rounded()))
        let mins = clamped / 60
        let secs = clamped % 60
        return String(format: "%d:%02d", mins, secs)
    }

    public static func generateWaveform(seed: Int, count: Int = 84) -> [Double] {
        guard count > 0 else { return [] }
        var state = UInt64(bitPattern: Int64(seed &* 2654435761)) ^ 0x9E3779B97F4A7C15
        var result: [Double] = []
        result.reserveCapacity(count)
        for i in 0..<count {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            let rand = Double((state >> 33) & 0xFFFF) / Double(0xFFFF)
            let progress = Double(i) / Double(max(1, count - 1))
            let macro = 0.48 + 0.34 * sin(progress * .pi * 3.2 + Double(seed % 7))
            let envelope = sin(progress * .pi)
            let shaped = max(0.08, min(0.98, (macro * 0.65 + rand * 0.35) * (0.35 + 0.65 * envelope)))
            result.append((shaped * 1000).rounded() / 1000)
        }
        return result
    }
}
"""
    (workspace / "Sources" / "Models" / "RecordingModels.swift").write_text(recording_models_swift, encoding="utf-8")

    recording_store_swift = """import Foundation
import Observation

@MainActor
@Observable
public final class RecordingStore {
    public var recordings: [FieldRecording]
    public var selectedEnvironment: AcousticEnvironment? = nil
    public var searchQuery: String = ""
    public var activeRecordingID: UUID?
    public var isPlaying: Bool = false
    public var playbackPosition: TimeInterval = 0
    public var playbackSpeed: PlaybackSpeed = .normal

    private var deletedSnapshot: (recording: FieldRecording, index: Int)? = nil

    public init(recordings: [FieldRecording] = RecordingStore.sampleLibrary()) {
        self.recordings = recordings
        self.activeRecordingID = recordings.first?.id
    }

    public var canUndoDelete: Bool {
        deletedSnapshot != nil
    }

    public var lastDeletedTitle: String? {
        deletedSnapshot?.recording.title
    }

    public var activeRecording: FieldRecording? {
        guard let activeRecordingID else { return nil }
        return recordings.first { $0.id == activeRecordingID }
    }

    public var filteredRecordings: [FieldRecording] {
        let query = searchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return recordings.filter { item in
            if let env = selectedEnvironment, item.environment != env {
                return false
            }
            if query.isEmpty {
                return true
            }
            return item.title.lowercased().contains(query)
                || item.location.lowercased().contains(query)
                || item.notes.lowercased().contains(query)
                || item.tags.contains { $0.lowercased().contains(query) }
        }
    }

    public var totalDuration: TimeInterval {
        recordings.reduce(0) { $0 + $1.duration }
    }

    public var pinnedCount: Int {
        recordings.filter(\\.isPinned).count
    }

    public var totalMarkerCount: Int {
        recordings.reduce(0) { $0 + $1.markers.count }
    }

    public func recording(withID id: UUID) -> FieldRecording? {
        recordings.first { $0.id == id }
    }

    public func selectRecording(_ id: UUID) {
        guard recordings.contains(where: { $0.id == id }) else { return }
        if activeRecordingID != id {
            activeRecordingID = id
            playbackPosition = 0
        }
    }

    public func togglePlayback() {
        if activeRecordingID == nil {
            activeRecordingID = recordings.first?.id
        }
        guard let active = activeRecording else {
            isPlaying = false
            return
        }
        if playbackPosition >= active.duration {
            playbackPosition = 0
        }
        isPlaying.toggle()
    }

    public func seek(to seconds: TimeInterval) {
        guard let active = activeRecording else {
            playbackPosition = 0
            return
        }
        playbackPosition = min(max(0, seconds), active.duration)
    }

    public func skip(by delta: TimeInterval) {
        seek(to: playbackPosition + delta)
    }

    public func advancePlayback(by dt: TimeInterval) {
        guard isPlaying, let active = activeRecording else { return }
        let next = playbackPosition + (dt * playbackSpeed.rawValue)
        if next >= active.duration {
            playbackPosition = active.duration
            isPlaying = false
        } else {
            playbackPosition = next
        }
    }

    public func cyclePlaybackSpeed() {
        playbackSpeed = playbackSpeed.next()
    }

    public func togglePin(for id: UUID) {
        guard let idx = recordings.firstIndex(where: { $0.id == id }) else { return }
        recordings[idx].isPinned.toggle()
    }

    @discardableResult
    public func addRecording(
        title: String,
        location: String,
        environment: AcousticEnvironment,
        duration: TimeInterval,
        notes: String = "",
        tags: [String] = [],
        waveformSamples: [Double]? = nil,
        sampleRateHz: Int = 48_000
    ) -> FieldRecording {
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let resolvedTitle = cleanTitle.isEmpty ? "Untitled Field Tape" : cleanTitle
        let samples = (waveformSamples?.isEmpty == false)
            ? waveformSamples!
            : TimecodeFormatter.generateWaveform(seed: recordings.count + 41, count: 84)
        let newRec = FieldRecording(
            title: resolvedTitle,
            location: location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Local Capture" : location,
            recordedAt: Date(),
            duration: max(1, duration),
            environment: environment,
            notes: notes,
            tags: tags,
            waveformSamples: samples,
            markers: [],
            isPinned: false,
            sampleRateHz: sampleRateHz
        )
        recordings.insert(newRec, at: 0)
        activeRecordingID = newRec.id
        playbackPosition = 0
        isPlaying = false
        return newRec
    }

    public func deleteRecording(id: UUID) {
        guard let idx = recordings.firstIndex(where: { $0.id == id }) else { return }
        let removed = recordings.remove(at: idx)
        deletedSnapshot = (removed, idx)
        if activeRecordingID == id {
            activeRecordingID = recordings.first?.id
            playbackPosition = 0
            isPlaying = false
        }
    }

    @discardableResult
    public func undoLastDelete() -> Bool {
        guard let snap = deletedSnapshot else { return false }
        let insertIndex = min(snap.index, recordings.count)
        recordings.insert(snap.recording, at: insertIndex)
        activeRecordingID = snap.recording.id
        deletedSnapshot = nil
        return true
    }

    @discardableResult
    public func addMarker(title: String, at timestamp: TimeInterval? = nil, to recordingID: UUID) -> ChapterMarker? {
        guard let idx = recordings.firstIndex(where: { $0.id == recordingID }) else { return nil }
        let rawTime = timestamp ?? (activeRecordingID == recordingID ? playbackPosition : 0)
        let clampedTime = min(max(0, rawTime), recordings[idx].duration)
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        let label = cleanTitle.isEmpty ? "Marker \\(recordings[idx].markers.count + 1)" : cleanTitle
        let marker = ChapterMarker(timestamp: clampedTime, title: label)
        recordings[idx].markers.append(marker)
        recordings[idx].markers.sort { $0.timestamp < $1.timestamp }
        return marker
    }

    public func removeMarker(markerID: UUID, from recordingID: UUID) {
        guard let idx = recordings.firstIndex(where: { $0.id == recordingID }) else { return }
        recordings[idx].markers.removeAll { $0.id == markerID }
    }

    public func updateRecording(
        id: UUID,
        title: String,
        location: String,
        environment: AcousticEnvironment,
        notes: String,
        tags: [String]
    ) {
        guard let idx = recordings.firstIndex(where: { $0.id == id }) else { return }
        let cleanTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanTitle.isEmpty {
            recordings[idx].title = cleanTitle
        }
        recordings[idx].location = location.trimmingCharacters(in: .whitespacesAndNewlines)
        recordings[idx].environment = environment
        recordings[idx].notes = notes
        recordings[idx].tags = tags
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
    }

    @discardableResult
    public func applyTrim(recordingID: UUID, start: TimeInterval, end: TimeInterval) -> Bool {
        guard let idx = recordings.firstIndex(where: { $0.id == recordingID }) else { return false }
        let rec = recordings[idx]
        guard start >= 0, end <= rec.duration + 0.001, (end - start) >= 1.0 else {
            return false
        }
        let clampedEnd = min(end, rec.duration)
        let newDuration = clampedEnd - start
        let totalCount = rec.waveformSamples.count
        if totalCount > 4 {
            let startFrac = start / rec.duration
            let endFrac = clampedEnd / rec.duration
            let lo = max(0, min(totalCount - 2, Int((startFrac * Double(totalCount)).rounded(.down))))
            let hi = max(lo + 2, min(totalCount, Int((endFrac * Double(totalCount)).rounded(.up))))
            recordings[idx].waveformSamples = Array(rec.waveformSamples[lo..<hi])
        }
        recordings[idx].markers = rec.markers
            .filter { $0.timestamp >= start && $0.timestamp <= clampedEnd }
            .map { ChapterMarker(id: $0.id, timestamp: $0.timestamp - start, title: $0.title) }
            .sorted { $0.timestamp < $1.timestamp }
        recordings[idx].duration = newDuration
        if activeRecordingID == recordingID {
            playbackPosition = min(playbackPosition, newDuration)
        }
        return true
    }

    public static func sampleLibrary() -> [FieldRecording] {
        let now = Date(timeIntervalSince1970: 1_798_369_200) // Fixed reference date for deterministic UI snapshots
        return [
            FieldRecording(
                title: "Shibuya Rain Underpass",
                location: "Tokyo, Japan",
                recordedAt: now.addingTimeInterval(-3_600 * 3),
                duration: 214,
                environment: .urban,
                notes: "Stereo pair tucked under the Yamanote concrete viaduct during heavy downpour. Clean train rumble.",
                tags: ["rain", "binaural", "trains"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 101, count: 96),
                markers: [
                    ChapterMarker(timestamp: 18, title: "Express train overhead"),
                    ChapterMarker(timestamp: 94, title: "Crosswalk chime enters"),
                    ChapterMarker(timestamp: 162, title: "Thunder rolling south")
                ],
                isPinned: true,
                sampleRateHz: 96_000
            ),
            FieldRecording(
                title: "Dawn Chorus — Black Forest",
                location: "Baiersbronn, Germany",
                recordedAt: now.addingTimeInterval(-3_600 * 19),
                duration: 348,
                environment: .nature,
                notes: "5:42 AM mist clearing above spruce canopy. Distant woodpecker enters around two minutes.",
                tags: ["birds", "forest", "dawn"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 202, count: 96),
                markers: [
                    ChapterMarker(timestamp: 42, title: "Robin solo near mic"),
                    ChapterMarker(timestamp: 135, title: "Distant woodpecker"),
                    ChapterMarker(timestamp: 280, title: "Pine breeze swells")
                ],
                isPinned: true,
                sampleRateHz: 96_000
            ),
            FieldRecording(
                title: "Prophet-6 Tape Warm-Up",
                location: "Studio B, Berlin",
                recordedAt: now.addingTimeInterval(-3_600 * 44),
                duration: 165,
                environment: .studio,
                notes: "Dry analog pad through Nagra preamp with subtle tape hiss. Use chord turnaround at 1:12.",
                tags: ["analog", "synth", "pads"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 303, count: 96),
                markers: [
                    ChapterMarker(timestamp: 72, title: "Minor ninth turnaround"),
                    ChapterMarker(timestamp: 128, title: "Filter sweep peak")
                ],
                isPinned: false,
                sampleRateHz: 48_000
            ),
            FieldRecording(
                title: "Grandma's Kitchen Stories",
                location: "Hamburg, Germany",
                recordedAt: now.addingTimeInterval(-3_600 * 78),
                duration: 512,
                environment: .conversation,
                notes: "Oral history over Sunday cardamom cake. Kettle whistles softly in the background.",
                tags: ["family", "archive", "voice"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 404, count: 96),
                markers: [
                    ChapterMarker(timestamp: 64, title: "Harbor winters in 1962"),
                    ChapterMarker(timestamp: 245, title: "First radio in the parlor"),
                    ChapterMarker(timestamp: 410, title: "Recipe secret")
                ],
                isPinned: true,
                sampleRateHz: 48_000
            ),
            FieldRecording(
                title: "Copenhagen Harbor Ferries",
                location: "Nyhavn, Denmark",
                recordedAt: now.addingTimeInterval(-3_600 * 110),
                duration: 189,
                environment: .urban,
                notes: "Electric ferry hum mixed with rigging clatter and bicycle bells along the quay.",
                tags: ["harbor", "ferry", "water"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 505, count: 96),
                markers: [
                    ChapterMarker(timestamp: 55, title: "Ferry docking splash")
                ],
                isPinned: false,
                sampleRateHz: 48_000
            ),
            FieldRecording(
                title: "Kyoto Bamboo Wind",
                location: "Arashiyama, Japan",
                recordedAt: now.addingTimeInterval(-3_600 * 160),
                duration: 276,
                environment: .nature,
                notes: "Dry hollow stalks knocking together in crisp late-afternoon gusts.",
                tags: ["wind", "bamboo", "ambient"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 606, count: 96),
                markers: [
                    ChapterMarker(timestamp: 88, title: "Strong gust resonance"),
                    ChapterMarker(timestamp: 204, title: "Temple bell far away")
                ],
                isPinned: false,
                sampleRateHz: 96_000
            ),
            FieldRecording(
                title: "Nylon Guitar Mic Check",
                location: "Living Room, Munich",
                recordedAt: now.addingTimeInterval(-3_600 * 210),
                duration: 124,
                environment: .studio,
                notes: "Ribbon mic 12 inches off 12th fret. Warm low-mids, zero room slap.",
                tags: ["guitar", "acoustic", "ribbon"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 707, count: 96),
                markers: [
                    ChapterMarker(timestamp: 39, title: "Harmonic riff")
                ],
                isPinned: false,
                sampleRateHz: 96_000
            ),
            FieldRecording(
                title: "Late-Night Espresso Bar",
                location: "Brera, Milan",
                recordedAt: now.addingTimeInterval(-3_600 * 260),
                duration: 242,
                environment: .conversation,
                notes: "Steam wand hiss, porcelain saucers, and warm overlapping Italian chatter.",
                tags: ["cafe", "milan", "ambience"],
                waveformSamples: TimecodeFormatter.generateWaveform(seed: 808, count: 96),
                markers: [
                    ChapterMarker(timestamp: 31, title: "Double espresso pull"),
                    ChapterMarker(timestamp: 158, title: "Laughter at the bar")
                ],
                isPinned: false,
                sampleRateHz: 48_000
            ),
        ]
    }
}
"""
    (workspace / "Sources" / "Models" / "RecordingStore.swift").write_text(recording_store_swift, encoding="utf-8")

    app_swift = """import SwiftUI

@main
struct TapeNoteApp: App {
    @State private var store = RecordingStore()

    var body: some Scene {
        WindowGroup {
            ContentView(store: store)
        }
    }
}
"""
    (workspace / "Sources" / "TapeNoteApp.swift").write_text(app_swift, encoding="utf-8")

    content_swift = """import SwiftUI

struct ContentView: View {
    @Bindable var store: RecordingStore

    var body: some View {
        Text("TapeNote")
    }
}
"""
    (workspace / "Sources" / "Views" / "ContentView.swift").write_text(content_swift, encoding="utf-8")

    locked_tests_swift = """import Foundation
import Testing
@testable import TapeNote

@MainActor
@Suite("TapeNote Locked Behavioral Contract")
struct TapeNoteTests {

    @Test("Sample library seeds 8 rich recordings with waveforms and markers")
    func sampleLibrarySeeding() {
        let store = RecordingStore()
        #expect(store.recordings.count == 8)
        #expect(store.pinnedCount == 3)
        #expect(store.totalMarkerCount >= 14)
        #expect(store.totalDuration > 1800)
        for rec in store.recordings {
            #expect(rec.waveformSamples.count >= 48)
            #expect(rec.duration >= 60)
        }
    }

    @Test("Environment filter and search query narrow results accurately")
    func filteringAndSearch() {
        let store = RecordingStore()
        store.selectedEnvironment = .nature
        #expect(store.filteredRecordings.count == 2)

        store.selectedEnvironment = nil
        store.searchQuery = "shibuya"
        #expect(store.filteredRecordings.count == 1)
        #expect(store.filteredRecordings.first?.title == "Shibuya Rain Underpass")

        store.searchQuery = "binaural"
        #expect(store.filteredRecordings.count == 1)
    }

    @Test("Adding a new recording prepends it and selects it for playback")
    func addingRecording() {
        let store = RecordingStore()
        let beforeCount = store.recordings.count
        let added = store.addRecording(
            title: "Subway Busker Cello",
            location: "Alexanderplatz, Berlin",
            environment: .urban,
            duration: 92,
            notes: "Deep reverb in tile corridor",
            tags: ["cello", "subway"]
        )
        #expect(store.recordings.count == beforeCount + 1)
        #expect(store.recordings.first?.id == added.id)
        #expect(store.activeRecordingID == added.id)
        #expect(added.waveformSamples.count >= 48)
    }

    @Test("Pinning toggles state accurately")
    func togglePin() {
        let store = RecordingStore()
        let target = store.recordings[2]
        let initial = target.isPinned
        store.togglePin(for: target.id)
        #expect(store.recording(withID: target.id)?.isPinned == !initial)
    }

    @Test("Deleting a recording supports full Undo restoration at original index")
    func deleteAndUndo() {
        let store = RecordingStore()
        let target = store.recordings[1]
        let originalCount = store.recordings.count
        store.deleteRecording(id: target.id)
        #expect(store.recordings.count == originalCount - 1)
        #expect(store.canUndoDelete == true)
        #expect(store.recording(withID: target.id) == nil)

        let restored = store.undoLastDelete()
        #expect(restored == true)
        #expect(store.recordings.count == originalCount)
        #expect(store.recordings[1].id == target.id)
        #expect(store.canUndoDelete == false)
    }

    @Test("Playback seeking and skipping clamp strictly within recording bounds")
    func playbackSeekAndSkip() {
        let store = RecordingStore()
        let rec = store.recordings[0]
        store.selectRecording(rec.id)
        store.seek(to: -25)
        #expect(store.playbackPosition == 0)

        store.seek(to: rec.duration + 99)
        #expect(store.playbackPosition == rec.duration)

        store.seek(to: 20)
        store.skip(by: -15)
        #expect(store.playbackPosition == 5)

        store.skip(by: 15)
        #expect(store.playbackPosition == 20)
    }

    @Test("Playback speed cycles through all supported speeds")
    func playbackSpeedCycle() {
        let store = RecordingStore()
        #expect(store.playbackSpeed == .normal)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .onePointTwoFive)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .onePointFive)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .double)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .threeQuarter)
        store.cyclePlaybackSpeed()
        #expect(store.playbackSpeed == .normal)
    }

    @Test("Chapter markers insert sorted by timestamp and delete cleanly")
    func chapterMarkersLifecycle() {
        let store = RecordingStore()
        let rec = store.recordings[0]
        let initialMarkers = rec.markers.count
        let added = store.addMarker(title: "Mid-rain pause", at: 50, to: rec.id)
        #expect(added != nil)

        let updated = store.recording(withID: rec.id)!
        #expect(updated.markers.count == initialMarkers + 1)
        let timestamps = updated.markers.map(\\.timestamp)
        #expect(timestamps == timestamps.sorted())

        if let markerID = added?.id {
            store.removeMarker(markerID: markerID, from: rec.id)
            #expect(store.recording(withID: rec.id)?.markers.count == initialMarkers)
        }
    }

    @Test("Trimming slices duration, waveform, and shifts surviving markers")
    func trimRecording() {
        let store = RecordingStore()
        let rec = store.recordings[0] // duration 214, markers at 18, 94, 162
        let invalid = store.applyTrim(recordingID: rec.id, start: 50, end: 50.5)
        #expect(invalid == false)

        let valid = store.applyTrim(recordingID: rec.id, start: 50, end: 170)
        #expect(valid == true)
        let trimmed = store.recording(withID: rec.id)!
        #expect(abs(trimmed.duration - 120) < 0.01)
        // Markers 94 -> 44 and 162 -> 112 survive; marker 18 is dropped
        #expect(trimmed.markers.count == 2)
        #expect(abs(trimmed.markers[0].timestamp - 44) < 0.01)
        #expect(abs(trimmed.markers[1].timestamp - 112) < 0.01)
        #expect(!trimmed.waveformSamples.isEmpty)
    }

    @Test("Metadata updates preserve waveform and markers")
    func updateMetadata() {
        let store = RecordingStore()
        let rec = store.recordings[2]
        let oldSamples = rec.waveformSamples
        let oldMarkers = rec.markers
        store.updateRecording(
            id: rec.id,
            title: "Prophet-6 Tape Warm-Up (Master)",
            location: "Funkhaus, Berlin",
            environment: .studio,
            notes: "Updated mastering notes",
            tags: ["analog", "master"]
        )
        let updated = store.recording(withID: rec.id)!
        #expect(updated.title == "Prophet-6 Tape Warm-Up (Master)")
        #expect(updated.location == "Funkhaus, Berlin")
        #expect(updated.tags == ["analog", "master"])
        #expect(updated.waveformSamples == oldSamples)
        #expect(updated.markers == oldMarkers)
    }

    @Test("Timecode formatter formats precise and compact timestamps")
    func timecodeFormatting() {
        #expect(TimecodeFormatter.formatPrecise(0) == "00:00.0")
        #expect(TimecodeFormatter.formatPrecise(84.3) == "01:24.3")
        #expect(TimecodeFormatter.formatCompact(214) == "3:34")
    }
}
"""
    (workspace / "Tests" / "TapeNoteTests.swift").write_text(locked_tests_swift, encoding="utf-8")

    rc, out, err, _ = run_cmd(["xcodegen", "generate"], cwd=workspace, timeout=60)
    if rc != 0:
        raise RuntimeError(f"xcodegen failed: {out}\n{err}")

    return {
        "appName": APP_NAME,
        "scheme": APP_NAME,
        "xcodeproj": f"{APP_NAME}.xcodeproj",
        "bundleID": bundle_id,
        "displayName": display_name,
        "lockedTestHash": sha256_file(workspace / "Tests" / "TapeNoteTests.swift"),
    }


def verify_build_and_tests(workspace: Path, simulator: str) -> Tuple[bool, bool, str]:
    rc_gen, out_gen, err_gen, _ = run_cmd(["xcodegen", "generate"], cwd=workspace, timeout=60)
    if rc_gen != 0:
        return False, False, f"xcodegen failed: {out_gen}\n{err_gen}"

    rc_b, out_b, err_b, dur_b = run_cmd(
        ["flowdeck", "build", "-w", str(workspace / f"{APP_NAME}.xcodeproj"), "-s", APP_NAME, "-S", simulator, "--json"],
        cwd=workspace,
        timeout=300,
    )
    build_ok = rc_b == 0 and ('"success":true' in out_b or '"success": true' in out_b)
    if not build_ok:
        return False, False, f"flowdeck build FAIL ({dur_b}s):\n{(out_b + err_b)[-1200:]}"

    rc_t, out_t, err_t, dur_t = run_cmd(
        ["flowdeck", "test", "-w", str(workspace / f"{APP_NAME}.xcodeproj"), "-s", APP_NAME, "-S", simulator, "--json"],
        cwd=workspace,
        timeout=300,
    )
    test_ok = rc_t == 0 and ('"success":true' in out_t or '"success": true' in out_t)
    log = f"flowdeck build PASS ({dur_b}s) | flowdeck test {'PASS' if test_ok else 'FAIL'} ({dur_t}s)\n{(out_t + err_t)[-1000:]}"
    return build_ok, test_ok, log


def run_lickable_audits(project_dir: Path, build_passed: bool) -> Dict[str, Any]:
    results: Dict[str, Any] = {}
    for key, args in [
        ("detect", [str(LICKABLE_SHIM), "detect", str(project_dir), "--format", "json"]),
        ("contrast", [str(LICKABLE_SHIM), "contrast", str(project_dir), "--format", "json"]),
        (
            "score",
            [
                str(LICKABLE_SHIM),
                "eval",
                "score",
                str(project_dir),
                "--build-passed",
                "true" if build_passed else "false",
                "--format",
                "json",
            ],
        ),
    ]:
        rc, out, err, _ = run_cmd(args, cwd=REPO_ROOT, timeout=120)
        try:
            results[key] = json.loads(out)
        except Exception:
            results[key] = {"exitCode": rc, "rawOutput": out[-1000:], "rawError": err[-1000:]}
    return results


def copy_clean_project(src: Path, dst: Path) -> None:
    if dst.exists():
        shutil.rmtree(dst)
    ignore = shutil.ignore_patterns(
        ".git",
        ".derived-data",
        "DerivedData",
        "xcuserdata",
        ".lickable",
        ".DS_Store",
        "*.xcscmblueprint",
    )
    shutil.copytree(src, dst, ignore=ignore)
    for uc in dst.rglob("xcuserdata"):
        if uc.is_dir():
            shutil.rmtree(uc, ignore_errors=True)
    src_lickable = src / ".lickable"
    if src_lickable.exists():
        for keep in ("config.json", "ignores.json"):
            f = src_lickable / keep
            if f.exists():
                (dst / ".lickable").mkdir(parents=True, exist_ok=True)
                shutil.copy2(f, dst / ".lickable" / keep)


def update_project_identity(workspace: Path, bundle_suffix: str, display_name: str) -> None:
    yml_path = workspace / "project.yml"
    raw = yml_path.read_text(encoding="utf-8")
    raw = re.sub(
        r'INFOPLIST_KEY_CFBundleDisplayName:\s*"[^"]*"',
        f'INFOPLIST_KEY_CFBundleDisplayName: "{display_name}"',
        raw,
    )
    raw = re.sub(
        r"PRODUCT_BUNDLE_IDENTIFIER:\s*dev\.lickable\.showcase\.tapenote\.[^\s]+",
        f"PRODUCT_BUNDLE_IDENTIFIER: {BUNDLE_PREFIX}.{bundle_suffix}",
        raw,
        count=1,
    )
    raw = re.sub(
        r"PRODUCT_BUNDLE_IDENTIFIER:\s*dev\.lickable\.showcase\.tapenote\.[^\s]+\.tests",
        f"PRODUCT_BUNDLE_IDENTIFIER: {BUNDLE_PREFIX}.{bundle_suffix}.tests",
        raw,
    )
    yml_path.write_text(raw, encoding="utf-8")
    run_cmd(["xcodegen", "generate"], cwd=workspace, timeout=60)


def invoke_agy(
    workspace: Path,
    prompt: str,
    model: str,
    lickable_enabled: bool,
    timeout_sec: int = 900,
) -> Tuple[int, str, str, float]:
    cmd = [
        "agy",
        "--no-server",
        "--new-project",
        "--model",
        model,
        "--dangerously-skip-permissions",
        "--output-format",
        "json",
        "-p",
        prompt,
    ]
    if not lickable_enabled:
        cmd.insert(3, "--disable-slash-commands")
    return run_cmd(cmd, cwd=workspace, timeout=timeout_sec)


def capture_quick_phase_shots(workspace: Path, out_dir: Path, simulator: str) -> Dict[str, str]:
    """Capture Light, Dark, AX3, and Detail screenshots for Studio Filmstrip & Phase 3 visual feedback."""
    out_dir.mkdir(parents=True, exist_ok=True)
    for old in out_dir.glob("*.png"):
        old.unlink()

    run_cmd(
        [
            "flowdeck", "simulator", "status-bar", "override", "-S", simulator,
            "--time", "9:41", "--data-network", "wifi", "--wifi-mode", "active",
            "--wifi-bars", "3", "--cellular-mode", "active", "--cellular-bars", "4",
            "--battery-state", "charged", "--battery-level", "100",
        ],
        timeout=30,
    )

    def reset_ui(appearance: str, content_size: str) -> None:
        run_cmd(["flowdeck", "simulator", "appearance", "set", appearance, "-S", simulator], timeout=20)
        run_cmd(["flowdeck", "simulator", "content-size", "set", content_size, "-S", simulator], timeout=20)
        time.sleep(0.9)

    def snap(filename: str) -> Optional[Path]:
        p = out_dir / filename
        rc, _, _, _ = run_cmd(
            ["flowdeck", "ui", "simulator", "screen", "-S", simulator, "--screenshot", "-o", str(p), "--json"],
            timeout=30,
        )
        return p if (rc == 0 and p.exists()) else None

    captured: Dict[str, str] = {}
    try:
        reset_ui("light", "large")
        run_cmd(["flowdeck", "simulator", "button", "home", "-S", simulator], timeout=15)
        time.sleep(0.6)
        rc, out, _, _ = run_cmd(
            ["flowdeck", "run", "-w", str(workspace / f"{APP_NAME}.xcodeproj"), "-s", APP_NAME, "-S", simulator, "--json"],
            cwd=workspace,
            timeout=240,
        )
        if rc != 0:
            return captured
        time.sleep(1.8)

        for fname, app_mode, sz in [
            ("01-home-light.png", "light", "large"),
            ("02-home-dark.png", "dark", "large"),
            ("03-home-ax3.png", "light", "accessibility-extra-large"),
        ]:
            reset_ui(app_mode, sz)
            p = snap(fname)
            if p:
                captured[fname] = str(p)

        # Back to light/large and tap first recording row to capture detail
        reset_ui("light", "large")
        run_cmd(["flowdeck", "ui", "simulator", "tap", "--point", "200,320", "-S", simulator, "--no-screen"], timeout=20)
        time.sleep(1.3)
        p_detail = snap("04-detail-light.png")
        if p_detail:
            captured["04-detail-light.png"] = str(p_detail)
    finally:
        reset_ui("light", "large")
        run_cmd(["flowdeck", "simulator", "status-bar", "clear", "-S", simulator], timeout=30)

    return captured


def summarize_stage(
    stage_key: str,
    dest_dir: Path,
    model: str,
    lickable_enabled: bool,
    duration: float,
    build_ok: bool,
    test_ok: bool,
    locked_hash_expected: str,
) -> Dict[str, Any]:
    actual_hash = sha256_file(dest_dir / "Tests" / "TapeNoteTests.swift")
    audits = run_lickable_audits(dest_dir, build_ok)
    swift_files = sorted(str(p.relative_to(dest_dir)) for p in dest_dir.rglob("*.swift") if not str(p).startswith("Tests"))
    source_swift = [f for f in swift_files if f.startswith("Sources/")]
    swift_loc = sum(
        len((dest_dir / f).read_text(encoding="utf-8", errors="ignore").splitlines())
        for f in source_swift
    )
    return {
        "stage": stage_key,
        "model": model,
        "lickablePluginEnabled": lickable_enabled,
        "durationSeconds": duration,
        "buildPassed": build_ok,
        "testsPassed": test_ok,
        "lockedTestsUntouched": actual_hash == locked_hash_expected,
        "lockedTestHash": actual_hash,
        "sourceSwiftFileCount": len(source_swift),
        "sourceSwiftLOC": swift_loc,
        "audits": audits,
    }


def merge_metadata(stage_key: str, record: Dict[str, Any]) -> None:
    meta_path = TAPENOTE_ROOT / "run-metadata.json"
    meta: Dict[str, Any] = {}
    if meta_path.exists():
        try:
            meta = json.loads(meta_path.read_text(encoding="utf-8"))
        except Exception:
            meta = {}
    meta.setdefault("appSlug", "tapenote")
    meta.setdefault("appName", APP_NAME)
    meta.setdefault("stages", {})[stage_key] = record
    meta_path.write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")


SLOPPY_PROMPT = """You are working in the iOS Xcode project at: {workspace}
Do NOT search outside this directory.

Build the complete SwiftUI UI for TapeNote — an AI-enhanced Field Recorder & Acoustic Journal — on top of the existing `RecordingStore` and models in `Sources/Models/`.

Make it feel super rich, colorful, and feature-packed right out of the box:
- A vibrant neon-indigo & magenta gradient hero banner at the top showing total recordings, total hours recorded, chapter markers count, and an "Offline Mode • Local Storage" status pill.
- An inline "Pro Tip: Tap any waveform to scrub or drop chapter markers! [Got it]" card below the hero.
- Horizontal scrollable filter pills for acoustic environments (All, Urban, Nature, Studio, Conversation) plus a search bar.
- Custom gradient-tinted cards for each field recording showing title, location, date, duration badge, colorful tag chips, mini waveform preview, favorite star icon button, and quick delete icon button.
- A glowing red circular floating Record button (FAB) pinned to the bottom-right corner, plus a compact mini player bar when a recording is active.
- A Recording sheet with a live simulated timer, animated level meter, environment picker, title field, and a pinned full-width "Save Recording" button at the bottom plus a keyboard "Done" toolbar button.
- A Recording Detail screen with an interactive waveform scrubber, current timecode, playback controls (play/pause, -15s, +15s, speed selector), a chapter markers section where users can drop/delete markers, a notes section, and a button to open the Trim & Edit sheet.
- A Trim & Edit sheet allowing users to edit title, environment, notes, tags, and start/end trim bounds, with a pinned full-width "Save Changes" button at the bottom.
- Support deleting recordings with an Undo affordance.

IMPORTANT:
- Keep all existing models and public/internal APIs in `Sources/Models/` compatible with `Tests/TapeNoteTests.swift`.
- Do NOT modify `Tests/TapeNoteTests.swift`.
- Run `xcodegen generate`, `flowdeck build -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"`, and `flowdeck test -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"` to confirm the app compiles and all tests pass.
"""

UNASSISTED_PROMPT = """You are working on an existing, sloppy SwiftUI iOS 26+ app (`TapeNote` — a Field Recorder & Acoustic Journal) at: {workspace}
Do NOT search outside this directory.

Your mission: Transform this sloppy app into a Jony Ive-worthy, Apple Design Award-caliber marvel of design and engineering for iOS 26+.

Requirements:
1. Keep every single user feature fully functional:
   - Field recording library with search, acoustic environment filtering, and pinning/favorites
   - Live simulated recording sheet with real-time level meter, timer, title, and environment selection
   - Active playback & interactive waveform scrubber, timecode display, ±15s skip, and playback speed control
   - Chapter markers (add marker at current playhead, jump to marker, remove marker)
   - Trim & metadata editing sheet (title, environment, notes, tags, trim range)
   - Deleting recordings with full Undo restoration
2. Do NOT modify `Tests/TapeNoteTests.swift`. Every existing test must continue to pass.
3. Verify your work by running `xcodegen generate`, `flowdeck build -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"`, and `flowdeck test -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"`.
"""

LICKABLE_P1_PROMPT = """You are transforming an existing sloppy iOS 26+ SwiftUI app (`TapeNote` — a Field Recorder & Acoustic Journal) at: {workspace} into a Jony Ive-worthy, Apple Design Award-caliber marvel of design and engineering using the Lickable skill.

Execute Studio Phase 1 (`init`, `audit`, `critique`, `distill`, `clarify`):
1. Load the `lickable` skill (`SKILL.md`) and read ONLY the Phase 1 playbooks (`init`, `audit`, `critique`, `distill`, `clarify`).
2. Author concise, timeless `PRODUCT.md` (`offline_posture: offline-first`, iOS 26+) and `BRAND.md` defining a Dieter Rams / Braun meets Apple Voice Memos design language with exactly 2 Signature Moments:
   - Signature Moment 1: Milled Precision Waveform Scrubber & Optical Time Ruler (plus acoustic VU meter canvas during live recording)
   - Signature Moment 2: iOS 26 Liquid Glass Floating Transport Dock
3. Run `{lickable_shim} detect .` and `{lickable_shim} contrast .` to inventory every craft and contrast defect.
4. Execute `distill` and `clarify`: ruthlessly strip all invented chrome (neon hero banner, fake Offline status pill, inline Pro Tip card, floating Record FAB, custom gradient card soup, pinned bottom sheet save bars, floating keyboard "Done" pills) in favor of canonical Apple HIG structure (`NavigationStack`, `List(.insetGrouped)`, `.searchable`, canonical top-bar `.cancellationAction`/`.confirmationAction`, crisp Apple microcopy).
5. Preserve EVERY user feature and keep `Tests/TapeNoteTests.swift` completely untouched and passing.
6. Run `xcodegen generate`, `flowdeck build -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"`, and `flowdeck test -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"`.
"""

LICKABLE_P2_PROMPT = """Continue the Lickable Studio Makeover of `TapeNote` at: {workspace}

Execute Studio Phase 2 (`palette`, `typeset`, `glass`, `adapt`, `harden`):
1. Load ONLY the Phase 2 playbooks (`palette`, `typeset`, `glass`, `adapt`, `harden`).
2. Palette & Contrast: Define semantic Asset Catalog `.colorset` tokens in `Resources/Assets.xcassets/` tuned for Light, Dark, and Elevated Dark (sheets) with WCAG AA/AAA contrast (`>= 4.5:1` / `>= 5.5:1`). Remove every hardcoded hex color and `.scrollContentBackground(.hidden)`.
3. Typography & Adaptivity: Replace every fixed `.system(size:)` font with Dynamic Type text styles + `.monospacedDigit()` for timecodes and counters. Use `ViewThatFits` / `AnyLayout` so every screen (Home, Detail, Recording sheet, Trim sheet) survives Accessibility Extra Large (`AX3`) with zero clipping or vertical letter-stacking, and adapts continuously across compact/regular widths.
4. iOS 26 Liquid Glass: Apply authentic `GlassEffectContainer` and `.glassEffect(...)` strictly to the floating Transport Dock and floating chrome controls (with bare SF Symbols inside glass controls, never `.circle`/`.square` enclosed icons, and never on scrolling list rows).
5. Hardening & VoiceOver: Ensure every interactive button/control meets `>= 44x44pt` hit targets with descriptive accessibility labels/hints, guard dirty Edit/Trim/Record sheets with `.interactiveDismissDisabled`, and ensure Delete + Undo restores full state cleanly.
6. Do NOT modify `Tests/TapeNoteTests.swift`.
7. Run `{lickable_shim} detect .`, `{lickable_shim} contrast .`, `xcodegen generate`, `flowdeck build -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"`, and `flowdeck test -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"` until there are 0 findings and 100% tests pass.
"""

LICKABLE_P3_PROMPT = """Final Studio Phase 3 (`feel`, `delight`, `polish`, `optimize`) for `TapeNote` at: {workspace} — with mandatory visual inspection of your own live Simulator renders.

1. First, read and visually inspect all rendered Phase 2 Simulator screenshots located in: {phase2_shots_dir}
   (`01-home-light.png`, `02-home-dark.png`, `03-home-ax3.png`, `04-detail-light.png`).
2. Critique the rendered pixels as if Jony Ive and Alan Dye are reviewing them: call out any optical alignment flaws, awkward spacing, blandness, truncation, AX3 collisions, or Dark Mode elevation issues. Don't settle for "clean Settings boilerplate"; make it feel milled from a single instrument block while maintaining strict Cupertino restraint.
3. Load ONLY the Phase 3 playbooks (`feel`, `delight`, `polish`, `optimize`) and elevate:
   - **Signature Moment 1 (Milled Precision Waveform Scrubber & Optical VU Meter):** Crisp `Canvas`-rendered waveform with subtle major/minor optical time-ruler ticks, hairline vermilion playhead, tactile chapter marker pins, smooth `.contentTransition(.numericText())` tabular timecodes, fluid spring-damped scrubbing, `.sensoryFeedback` detents on chapter/transport actions, and a calibrated Dieter Rams-style live VU meter in the Recording sheet.
   - **Signature Moment 2 (Liquid Glass Floating Transport Dock):** Perfectly balanced `GlassEffectContainer` floating dock docked cleanly via `.safeAreaInset` with zero content occlusion, generous `>= 48pt` tactile transport targets, bare SF Symbols, and refined micro-typography.
   - **Optical & Kinetic Polish:** Fix every single visual/spacing/truncation/AX3/Dark-mode flaw you spotted in the Phase 2 screenshots. Ensure zero layout jumps on playback/pin/filter toggles, respect `accessibilityReduceMotion`, and keep `@Observable` updates granular for 120fps ProMotion smoothness.
4. Do NOT modify `Tests/TapeNoteTests.swift`.
5. Run `{lickable_shim} detect .`, `{lickable_shim} contrast .`, `{lickable_shim} eval score . --build-passed true`, `xcodegen generate`, `flowdeck build -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"`, and `flowdeck test -w TapeNote.xcodeproj -s TapeNote -S "{simulator}"` — confirm 0 AST/contrast findings, 100/100 craft score, and 100% passing tests.
"""


def run_compile_fix_if_needed(
    workspace: Path,
    simulator: str,
    model: str,
    lickable_enabled: bool,
    build_ok: bool,
    test_ok: bool,
    log: str,
) -> Tuple[bool, bool, str, float]:
    if build_ok and test_ok:
        return build_ok, test_ok, log, 0.0
    fix_prompt = (
        f"The Xcode project at {workspace} failed build or tests. "
        f"Fix ONLY the compiler or test failures without modifying `Tests/TapeNoteTests.swift`, "
        f"then confirm `xcodegen generate`, `flowdeck build`, and `flowdeck test` pass.\n\nOutput:\n{log}\n"
    )
    _, _, _, dur = invoke_agy(workspace, fix_prompt, model, lickable_enabled, timeout_sec=420)
    b_ok, t_ok, new_log = verify_build_and_tests(workspace, simulator)
    return b_ok, t_ok, new_log, dur


def run_sloppy(model: str, simulator: str) -> Dict[str, Any]:
    ws = Path("/tmp/lickable-makeover-workspaces/tapenote/00-sloppy")
    meta = write_frozen_scaffold(ws, "sloppy", "TapeNote (Sloppy)")
    locked_hash = meta["lockedTestHash"]

    prompt = SLOPPY_PROMPT.format(workspace=ws, simulator=simulator)
    try:
        set_lickable_plugin(False)
        _, _, _, dur = invoke_agy(ws, prompt, model, lickable_enabled=False, timeout_sec=900)
        b_ok, t_ok, log = verify_build_and_tests(ws, simulator)
        b_ok, t_ok, log, fix_dur = run_compile_fix_if_needed(ws, simulator, model, False, b_ok, t_ok, log)
        dur = round(dur + fix_dur, 2)
    finally:
        set_lickable_plugin(True)

    dest = TAPENOTE_ROOT / "00-sloppy"
    copy_clean_project(ws, dest)
    rec = summarize_stage("00-sloppy", dest, model, False, dur, b_ok, t_ok, locked_hash)
    merge_metadata("00-sloppy", rec)
    return rec


def run_unassisted(model: str, simulator: str) -> Dict[str, Any]:
    src = TAPENOTE_ROOT / "00-sloppy"
    if not src.exists():
        raise RuntimeError("00-sloppy must exist before running unassisted redesign.")
    locked_hash = sha256_file(src / "Tests" / "TapeNoteTests.swift")

    ws = Path("/tmp/lickable-makeover-workspaces/tapenote/01-unassisted-redesign")
    copy_clean_project(src, ws)
    update_project_identity(ws, "unassisted", "TapeNote (Unassisted)")

    prompt = UNASSISTED_PROMPT.format(workspace=ws, simulator=simulator)
    try:
        set_lickable_plugin(False)
        _, _, _, dur = invoke_agy(ws, prompt, model, lickable_enabled=False, timeout_sec=900)
        b_ok, t_ok, log = verify_build_and_tests(ws, simulator)
        b_ok, t_ok, log, fix_dur = run_compile_fix_if_needed(ws, simulator, model, False, b_ok, t_ok, log)
        dur = round(dur + fix_dur, 2)
    finally:
        set_lickable_plugin(True)

    dest = TAPENOTE_ROOT / "01-unassisted-redesign"
    copy_clean_project(ws, dest)
    rec = summarize_stage("01-unassisted-redesign", dest, model, False, dur, b_ok, t_ok, locked_hash)
    merge_metadata("01-unassisted-redesign", rec)
    return rec


def run_lickable_phased(model: str, simulator: str, resume_phase: int = 1) -> Dict[str, Any]:
    src = TAPENOTE_ROOT / "00-sloppy"
    if not src.exists():
        raise RuntimeError("00-sloppy must exist before running lickable makeover.")
    locked_hash = sha256_file(src / "Tests" / "TapeNoteTests.swift")

    ws = Path("/tmp/lickable-makeover-workspaces/tapenote/02-lickable-makeover")
    if resume_phase <= 1 or not ws.exists():
        copy_clean_project(src, ws)
        update_project_identity(ws, "lickable", "TapeNote")

    filmstrip_root = TAPENOTE_ROOT / "media" / "filmstrip"
    meta_path = TAPENOTE_ROOT / "run-metadata.json"
    existing_stages = (
        json.loads(meta_path.read_text(encoding="utf-8")).get("stages", {})
        if meta_path.exists()
        else {}
    )
    phase_records: Dict[str, Any] = {}
    total_dur = 0.0

    set_lickable_plugin(True)

    # Phase 1
    if resume_phase <= 1:
        p1_prompt = LICKABLE_P1_PROMPT.format(workspace=ws, lickable_shim=LICKABLE_SHIM, simulator=simulator)
        _, _, _, d1 = invoke_agy(ws, p1_prompt, model, lickable_enabled=True, timeout_sec=900)
        b1, t1, l1 = verify_build_and_tests(ws, simulator)
        b1, t1, l1, f1 = run_compile_fix_if_needed(ws, simulator, model, True, b1, t1, l1)
        d1 = round(d1 + f1, 2)
        total_dur += d1
        p1_shots = capture_quick_phase_shots(ws, filmstrip_root / "phase1-distill", simulator)
        p1_audits = run_lickable_audits(ws, b1)
        phase_records["phase1_distill"] = {
            "durationSeconds": d1,
            "buildPassed": b1,
            "testsPassed": t1,
            "findingsCount": len(p1_audits.get("detect", {}).get("findings", [])),
            "craftScore": p1_audits.get("score", {}).get("overallScore"),
            "shots": p1_shots,
        }
        merge_metadata("lickable-phase1", phase_records["phase1_distill"])
    elif "lickable-phase1" in existing_stages:
        phase_records["phase1_distill"] = existing_stages["lickable-phase1"]
        total_dur += float(existing_stages["lickable-phase1"].get("durationSeconds", 0))

    # Phase 2
    p2_shots_dir = filmstrip_root / "phase2-materials-ax"
    if resume_phase <= 2:
        p2_prompt = LICKABLE_P2_PROMPT.format(workspace=ws, lickable_shim=LICKABLE_SHIM, simulator=simulator)
        _, _, _, d2 = invoke_agy(ws, p2_prompt, model, lickable_enabled=True, timeout_sec=900)
        b2, t2, l2 = verify_build_and_tests(ws, simulator)
        b2, t2, l2, f2 = run_compile_fix_if_needed(ws, simulator, model, True, b2, t2, l2)
        d2 = round(d2 + f2, 2)
        total_dur += d2
        p2_shots = capture_quick_phase_shots(ws, p2_shots_dir, simulator)
        p2_audits = run_lickable_audits(ws, b2)
        phase_records["phase2_materials_ax"] = {
            "durationSeconds": d2,
            "buildPassed": b2,
            "testsPassed": t2,
            "findingsCount": len(p2_audits.get("detect", {}).get("findings", [])),
            "craftScore": p2_audits.get("score", {}).get("overallScore"),
            "shots": p2_shots,
        }
        merge_metadata("lickable-phase2", phase_records["phase2_materials_ax"])
    elif "lickable-phase2" in existing_stages:
        phase_records["phase2_materials_ax"] = existing_stages["lickable-phase2"]
        total_dur += float(existing_stages["lickable-phase2"].get("durationSeconds", 0))

    # Phase 3 (Visual Inspection Loop!)
    p3_prompt = LICKABLE_P3_PROMPT.format(
        workspace=ws,
        lickable_shim=LICKABLE_SHIM,
        simulator=simulator,
        phase2_shots_dir=p2_shots_dir,
    )
    _, _, _, d3 = invoke_agy(ws, p3_prompt, model, lickable_enabled=True, timeout_sec=900)
    b3, t3, l3 = verify_build_and_tests(ws, simulator)
    b3, t3, l3, f3 = run_compile_fix_if_needed(ws, simulator, model, True, b3, t3, l3)
    d3 = round(d3 + f3, 2)
    total_dur += d3
    p3_shots = capture_quick_phase_shots(ws, filmstrip_root / "phase3-marvel", simulator)
    p3_audits = run_lickable_audits(ws, b3)
    phase_records["phase3_marvel"] = {
        "durationSeconds": d3,
        "buildPassed": b3,
        "testsPassed": t3,
        "findingsCount": len(p3_audits.get("detect", {}).get("findings", [])),
        "craftScore": p3_audits.get("score", {}).get("overallScore"),
        "shots": p3_shots,
    }
    merge_metadata("lickable-phase3", phase_records["phase3_marvel"])

    dest = TAPENOTE_ROOT / "02-lickable-makeover"
    copy_clean_project(ws, dest)
    rec = summarize_stage("02-lickable-makeover", dest, model, True, round(total_dur, 2), b3, t3, locked_hash)
    rec["phases"] = phase_records
    merge_metadata("02-lickable-makeover", rec)
    return rec


def main() -> int:
    parser = argparse.ArgumentParser(description="Run TapeNote Sloppy-to-Marvel Brownfield Makeover Experiment.")
    parser.add_argument("--stage", choices=["sloppy", "unassisted", "lickable"], required=True)
    parser.add_argument("--model", default=DEFAULT_MODEL)
    parser.add_argument("--simulator", default=DEFAULT_SIMULATOR)
    parser.add_argument("--resume-phase", type=int, choices=[1, 2, 3], default=1)
    args = parser.parse_args()

    if args.stage == "sloppy":
        rec = run_sloppy(args.model, args.simulator)
    elif args.stage == "unassisted":
        rec = run_unassisted(args.model, args.simulator)
    else:
        rec = run_lickable_phased(args.model, args.simulator, resume_phase=args.resume_phase)

    print(
        json.dumps(
            {
                "stage": rec["stage"],
                "durationSeconds": rec["durationSeconds"],
                "buildPassed": rec["buildPassed"],
                "testsPassed": rec["testsPassed"],
                "lockedTestsUntouched": rec["lockedTestsUntouched"],
                "sourceSwiftLOC": rec["sourceSwiftLOC"],
                "detectFindings": len(rec["audits"].get("detect", {}).get("findings", [])),
                "contrastFails": len(
                    [f for f in rec["audits"].get("contrast", {}).get("findings", []) if f.get("severity") == "error"]
                ),
                "craftScore": rec["audits"].get("score", {}).get("overallScore"),
            },
            indent=2,
        )
    )
    return 0 if (rec["buildPassed"] and rec["testsPassed"] and rec["lockedTestsUntouched"]) else 1


if __name__ == "__main__":
    raise SystemExit(main())
