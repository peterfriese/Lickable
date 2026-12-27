# Lickable Platform Overlay — macOS

Apply this overlay alongside the shared Cupertino Craft Floor whenever `PRODUCT.md`, `.xcodeproj`, or `Package.swift` targets **macOS** (`macos` Lick auto-enabled).

> **Authoritative Apple Resource Routing:**
> 1. Read local Xcode `AdditionalDocumentation/AppKit-Implementing-Liquid-Glass-Design.md` and `SwiftUI-New-Toolbar-Features.md`.
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/designing-for-macos.md`, `the-menu-bar.md`, `windows.md`, `settings.md`, `toolbars.md`.

---

## Core Principle: A Mac App Is Not an Enlarged iOS Sheet

macOS rewards precision pointer control, full keyboard navigation, multiple independent windows, and an authoritative menu bar. Never ship raw iOS-isms onto the desktop.

---

## macOS Craft Checklist

### 1. Menu Bar `Commands` & Keyboard-First Ergonomics (`LK-MAC03`)
- Expose every primary action through `.commands { CommandGroup(...) { ... } }` on the `Scene` with standard macOS keyboard shortcuts (`⌘N`, `⌘F`, `⌘,`, `⌘⌫`, `⌘Z` / `⇧⌘Z`).
- Ensure every interactive control participates in Tab focus (`@FocusState`) with native system focus rings — never strip focus rings.

### 2. Native `Settings` Scene (`LK-MAC01`)
- Present preferences via SwiftUI's dedicated `Settings { SettingsView() }` scene (automatically wired to `AppName → Settings…` and `⌘,`) instead of an iOS-style pushed settings sheet inside the main sidebar.
- Use `TabView` with compact `Form` sections (`.formStyle(.grouped)`) inside `Settings`.

### 3. Multi-Window & Resizable Workspace Hygiene
- Support independent windows (`WindowGroup`, `Window`, `DocumentGroup`) with clean `.defaultSize(...)`, `.windowResizability(...)`, and scene-scoped state (`@FocusedValue` / `@FocusedBinding`) — never global singleton window state.
- Use `NavigationSplitView` + `.inspector(isPresented:)` for master–detail–inspector desktop workspaces.

### 4. Customizable Toolbars & Pointer Density
- Use `.toolbar(id:)` with `ToolbarItem(id:)` so users can customize their toolbar.
- Respect macOS compact pointer density: avoid oversized 56pt iOS-style mobile buttons and giant touch-padded cards on desktop.
- Support hover states (`.onHover`), right-click `.contextMenu`, and drag-and-drop (`.draggable` / `.dropDestination`).

### 5. Guard iOS-Only Modifiers (`LK-MAC02`)
- Never call `.navigationBarTitleDisplayMode(...)`, `.tabViewStyle(.page)`, or `.statusBarHidden(...)` unconditionally in shared multi-platform views — wrap in `#if os(iOS)` or use cross-platform equivalents.
