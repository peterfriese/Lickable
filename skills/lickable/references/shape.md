# `lickable shape` — Pre-Code SwiftUI UX & Navigation Architecture Brief

Use `lickable shape` **before writing SwiftUI views** for a new feature, screen, or major flow. A 2-minute architectural brief prevents days of refactoring custom containers back into canonical Apple structure.

> **Authoritative Apple Resource Routing:**
> 1. Check local Xcode `AdditionalDocumentation/SwiftUI-New-Toolbar-Features.md` and `swiftui-specialist`.
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/navigation-and-search.md`, `modality.md`, `lists-and-tables.md`, `sheets.md`.

---

## Pre-Flight

1. Run `scripts/lickable context` (or inspect `PRODUCT.md` & `BRAND.md`) to confirm `min_ios_version`, `targets_ipad`, `targets_iphone_duo`, `offline_posture`, Cupertino Neighbors, active **Soul** (if declared, check its `shape` guidance via `scripts/lickable soul show <id>`), and Signature Moments.
2. State the single primary user job this screen/flow accomplishes in one sentence.

---

## The 6 Architecture Decisions to Lock Before Coding

### 1. Navigation Topology
Choose the simplest canonical shell that matches the hierarchy:
- **Flat peer destinations (2–5 sections):** `TabView` (with `Tab` API on iOS 18+; floating Liquid Glass tab bar & optional `.tabBarMinimizeBehavior` on iOS 26+; `.tabViewStyle(.sidebarAdaptable)` when targeting iPad).
- **Master → Detail browsing (notes, mail, files, playlists):** `NavigationSplitView` (collapses cleanly to a stack on compact iPhone, expands to 2/3 columns on iPad and unfolded iPhone Duo).
- **Linear drill-down:** `NavigationStack` with typed `NavigationPath` / `.navigationDestination(for:)`.

### 2. Modality Choice (Push vs. Sheet vs. Inspector vs. Popover)
- **Push (`NavigationLink`):** Browsing deeper into content hierarchy.
- **Sheet (`.sheet`):** Self-contained creation, editing, or multi-step task with explicit Cancel/Done in top bar (`ToolbarItem(placement: .cancellationAction)` / `.confirmationAction`). Always wrap `Form` sheets in `NavigationStack` (`LK-K03`) and guard dirty state with `.interactiveDismissDisabled` (`LK-K01`).
- **Inspector (`.inspector`):** Non-blocking metadata/properties panel alongside main content on regular widths (collapses to sheet on compact).
- **Popover (`.popover`):** Compact single-purpose control anchored to a toolbar item (automatically adapts to sheet on compact iPhone).
- **Confirmation Dialog / Alert:** Strictly for irreversible or destructive confirmation with `role: .destructive` and verb-specific copy (`LK-K02`).

### 3. Content Container
- **Structured lists & settings:** `List(.insetGrouped)` / `List(.plain)` or `Form` with `Section`s — never single-column `ScrollView { LazyVStack }` fake cards (`LK-S17`).
- **Visual galleries / media grids:** `ScrollView` + `LazyVGrid(columns: [GridItem(.adaptive(minimum: ...))])` (`LK-A01`).
- **Editorial / long-form reading:** `ScrollView` with readable `.frame(maxWidth: 680)` centered on wide canvases.

### 4. Toolbar & Action Budget
- **Primary CTA:** At most 1 prominent/primary action per viewport (e.g., `+` add button or top-bar `.confirmationAction`).
- **Secondary actions:** Collapse 3+ secondary actions into a single trailing `Menu` with bare SF Symbols (`"ellipsis"`).
- **Search:** Native `.searchable(text:)` on the navigation container rather than a hand-rolled text box.

### 5. All 5 UI States Designed Up Front
Before coding, explicitly define:
1. **Populated (Normal):** Typical density + long 2–3 line titles + AX2 Dynamic Type.
2. **Empty:** Native `ContentUnavailableView` with warm, domain-authentic copy and one clear CTA.
3. **Search Empty:** `ContentUnavailableView.search(text: query)`.
4. **Loading:** Instant local reads show zero spinner; async loads >300ms show calm inline `ProgressView` or `.redacted(reason: .placeholder)`.
5. **Error / Offline:** Respect `PRODUCT.md` `offline_posture` (quiet by default on `offline-first`; honest inline retry when a remote action fails).

### 6. Signature Moment & Restraint Check
- Confirm whether this screen owns one of the 1–2 `BRAND.md` Signature Moments. If **no**, stay 100% on the Cupertino Craft Floor.
- Explicitly list what chrome you are **leaving out** (no inline tips, no redundant banners, no extra floating buttons).

---

## Output Format

Deliver a concise ≤40-line **Shape Brief** covering those 6 decisions, then wait for user confirmation (or proceed to code if the user asked you to shape & build directly).
