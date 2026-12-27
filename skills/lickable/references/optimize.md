# `lickable optimize` — 120fps ProMotion Feel & SwiftUI Rendering Hygiene

Use `lickable optimize` when scrolling stutters, animations drop frames, lists flicker on updates, or views re-evaluate excessively. Fluid 120fps responsiveness is a core part of native Apple feel.

> **Authoritative Apple Resource Routing:**
> 1. **Load `swiftui-specialist` first** (if installed) for authoritative `@Observable`, `ForEach` / `List` fast-path, and invalidation guidance.
> 2. Consult `swiftui-whats-new-27` (if targeting iOS 27) for modern `AsyncImage` caching & `URLSession` behavior.

---

## The 6 ProMotion Performance Checks

### 1. Structural Identity & List Fast Path (`LK-S11`, `LK-P02`, `LK-P03`, `LK-P04`)
- Never use `AnyView` inside `ForEach` or `List` (`LK-P02`) — it defeats SwiftUI's structural diffing.
- Never key `ForEach` by `enumerated()` offsets (`LK-S11`) or mutable `id: \.self` (`LK-P03`).
- Never run inline `.filter(...)` or `.sorted(...)` inside `ForEach(...)` inside `body` (`LK-P04`) — precompute or cache derived collections when inputs change.
- Keep `ForEach` row views single-root and lightweight so `List` stays on SwiftUI's eager cell-recycling fast path.

### 2. `@Observable` Granularity & View Invalidation (`LK-P07`, `LK-P08`)
- Prefer Swift Observation (`@Observable`) over legacy `ObservableObject` on iOS 17+ so views only invalidate for the exact properties they actually read inside `body`.
- Never instantiate an `@ObservedObject` inline (`@ObservedObject var vm = ViewModel()` recreates on every parent re-render!).
- Never kick off synchronous I/O, JSON decoding, `DateFormatter` allocation, or `URLSession` calls inside `body` (`LK-P08`) — move work to `.task(id:)` and cache formatters/styles.
- Split fast-changing subviews (live timers, audio meters, scroll offset readers) into tiny leaf views so 60–120Hz ticks never re-evaluate the entire parent screen.

### 3. Smooth Image Loading & Downsampling (`LK-X04`)
- Always give `AsyncImage` a fixed `.frame(...)` / `.aspectRatio(...)` placeholder so scrolling never jumps as images finish loading.
- Downsample large remote/photo-library images to display pixel size off the main actor (`CGImageSourceCreateThumbnailAtIndex` or `UIImage.preparingThumbnail(of:)`) before decoding on screen.
- Avoid applying expensive `.shadow(radius:)` or `.blur()` dynamically to every scrolling `List` row; use `.drawingGroup()` only after profiling proves a bottleneck.

### 4. Animation & Glass Frame Budget (`LK-P01`, `LK-G01`, `LK-G02`)
- Eliminate unscoped `.animation(_:)` without `value:` (`LK-P01`).
- Never apply `.glassEffect()` to scrolling `List` rows (`LK-G01`) or stack `.glassEffect()` with `.ultraThinMaterial` (`LK-G02`).
- Use `.visualEffect` / `.scrollTransition` instead of `GeometryReader` + `@State` preference loops during scrolling.

### 5. Lazy Containers Done Right
- Inside vertical lists, prefer `List` (true cell recycling) over `ScrollView { LazyVStack }` (`LK-S17`), and never nest an unbounded `VStack` of hundreds of rows inside a `ScrollView`.

### 6. Live Verification
Run `scripts/lickable detect` (focusing on `LK-P*`, `LK-S11`, `LK-S15`, `LK-G01`, `LK-G02`, `LK-X04`) and scroll/interact rapidly on Simulator (or profile with Xcode Instruments SwiftUI template) to verify butter-smooth motion with zero layout jumps.
