# Lickable Icon System — Liquid Glass Lollipop Design & Generation Spec

Every Lickable plugin icon and **Lick** (modular rule pack) badge belongs to a single, geometry-locked **Liquid Glass Lollipop** icon family. All icons share identical squircle geometry, camera angle, lighting, glass stick, and 2-ribbon swirl structure — differing **only** in glass color flavor and caustic glow so any set of Licks reads as one cohesive Apple-native system.

---

## 1. Visual & Optical Constants

| Property | Exact Specification |
| :--- | :--- |
| **Output Format** | 32-bit RGBA PNG (`sRGB`, premultiplied alpha, fully transparent outside the squircle) |
| **Canvas Size** | `1024 × 1024 px` (standard Apple HIG master icon resolution) |
| **Outer Icon Margin** | `9.5%` per side (`97 px` inset → `830 × 830 px` active squircle centered in the canvas) |
| **Squircle Corner Ratio** | `cornerRadius = squircleSide × 0.2237` (Apple macOS/iOS continuous icon curve) |
| **Squircle Base Material** | Deep midnight-graphite anodized dark glass (`#141820`–`#242A36` gradient) with a crisp concentric specular bezel rim |
| **Lollipop Geometry** | Tilted ~45° diagonal: translucent frosted silver-glass stick extending toward bottom-left; round Liquid Glass candy head positioned slightly upper-right of center |
| **Swirl Structure** | Simplified **2-ribbon translucent Liquid Glass spiral** (bold enough to remain legible at `32 × 32 px`) with crisp top-left white specular arc |
| **Caustic Bounce Light** | Soft translucent colored refraction glow cast onto the dark graphite ground immediately beneath the lower-right rim of the lollipop head |
| **Hard Prohibitions** | Zero text, zero letters/numbers, zero faces/tongues, zero dark clipart outlines, zero drop shadows baked outside the transparent squircle alpha mask |

---

## 2. Master Geometry Anchor

To guarantee pixel-identical alignment across every Lick flavor, **always generate new flavors as image-to-image edits anchored to the canonical flagship icon**:

- **Canonical Anchor File:** [`assets/logo.png`](../logo.png) *(Flagship · Aqua-Prismatic)*

Never generate a new Lick flavor from text-only prompts from scratch — text-only prompts drift in squircle size, lollipop scale, swirl tightness, and stick angle.

---

## 3. Exact Image-Generation Prompt Template

When creating a new Lick icon using an image-editing model (e.g., Nano Banana / Gemini image editing), pass [`assets/logo.png`](../logo.png) as the reference image and use this exact prompt verbatim, filling only the four `{{PLACEHOLDERS}}`:

```text
Edit this exact reference icon so the geometry, squircle size, dark graphite background, diagonal lollipop position, frosted glass stick, and 2-ribbon Liquid Glass swirl stay 100% identical — ONLY change the lollipop's glass colors and caustic glow underneath:
Reference image: assets/logo.png

Flavor — "{{FLAVOR_NAME}}" (for the `{{LICK_ID}}` Lick):
- Recolor the translucent 2-ribbon Liquid Glass swirl to {{RIBBON_COLORS}} inside crystal-clear glass.
- Cast a {{CAUSTIC_COLOR}} caustic reflection onto the dark graphite squircle below.
- Keep everything else (squircle rim, clean neutral studio background, stick, angle, 2-ribbon swirl shape) pixel-consistent with the reference. Zero text.
```

### Flavor Selection Rules (Avoid Visual Collisions)
1. Check the **Flavor Registry** below before choosing colors — every Lick must be distinguishable at `32 × 32 px` and in dark/light UIs.
2. Prefer **1–2 saturated optical pigments** inside crystal-clear glass (or intentional monochrome like `restraint` / `liquid-glass`); avoid muddy 4-color rainbows.
3. Match the **caustic glow** underneath the candy head to the dominant ribbon pigment so the glass feels physically lit.

---

## 4. Exact Post-Processing Pipeline (`export-icon.swift`)

Raw generated images often ship as opaque JPEGs/PNGs with a bright studio backdrop and outer drop shadow. Always normalize generated images through the checked-in, zero-dependency macOS Swift + CoreGraphics script [`assets/licks/export-icon.swift`](./export-icon.swift):

```bash
swift assets/licks/export-icon.swift /path/to/raw-generated.jpg assets/licks/<lick-id>.png
```

Optional custom size (defaults to `1024`):
```bash
swift assets/licks/export-icon.swift /path/to/raw-generated.jpg assets/licks/<lick-id>.png --size 512
```

### What `export-icon.swift` Does Step-by-Step
1. **Center-Axis Edge Detection:** Scans inward along the horizontal and vertical midlines (`y = h/2`, `x = w/2`), treating pixels with `alpha < 16` or perceived luminance `0.299R + 0.587G + 0.114B > 130` as studio backdrop, locating the exact dark squircle bounding box.
2. **Anti-Fringe Crop (`2 px` Inset):** Insets the detected bounding box by `2 px` on all four sides to eliminate any bright JPEG anti-aliasing halo along the outer rim.
3. **Apple Icon Grid Normalization:** Allocates a transparent `1024 × 1024` sRGB RGBA `CGContext` (`.high` interpolation) with `pad = round(size × 0.095)` (`97 px` on each side → `830 × 830` active icon rect).
4. **Squircle Alpha Clip:** Clips to `CGPath(roundedRect: drawRect, cornerWidth: side × 0.2237, cornerHeight: side × 0.2237)` and draws the cropped icon cleanly inside.
5. **Lossless PNG Export:** Writes the final transparent RGBA PNG via `CGImageDestination` (`UTType.png`).

---

## 5. Official 14-Flavor Registry

| Lick / Role | Flavor Name | Swirl Ribbon Pigments | Caustic Bounce Glow | Asset File |
| :--- | :--- | :--- | :--- | :--- |
| **Flagship Logo** | **Aqua-Prismatic** | Aqua-Cyan, Electric Sapphire & Iridescent Coral-Pink edge | Aqua-cyan + subtle magenta | [`assets/logo.png`](../logo.png) |
| **`core-ios`** | **Classic Aqua Sapphire** | Cerulean Sapphire Blue & Luminous Ice-Aqua Cyan | Pure azure-cyan | [`core-ios.png`](./core-ios.png) |
| **`liquid-glass`** | **Crystal Prism** | Colorless optical crystal glass + delicate spectral dispersion | Crisp icy-white spectral rays | [`liquid-glass.png`](./liquid-glass.png) |
| **`accessibility`** | **Cobalt & Sunburst Gold** | Deep Royal Cobalt Blue & Luminous Sunburst Amber-Gold | Warm gold & royal cobalt | [`accessibility.png`](./accessibility.png) |
| **`restraint`** | **Smoked Pearl & Quartz** | Frosted Pearl White, Silver Titanium & Smoked Charcoal Crystal | Subtle cool silver-white | [`restraint.png`](./restraint.png) |
| **`asset-contrast`** | **Warm Coral-Tangerine** | Translucent Ruby-Coral & Glowing Tangerine | Warm amber-coral | [`asset-contrast.png`](./asset-contrast.png) |
| **`adapt` / `iphone-duo`** | **Emerald Mint & Turquoise** | Translucent Emerald Green, Spearmint & Jade-Turquoise | Soft emerald-mint | [`adapt.png`](./adapt.png) |
| **`surfaces`** | **Ultraviolet Amethyst** | Amethyst Violet, Orchid Purple & Raspberry-Magenta | Lush violet-magenta | [`surfaces.png`](./surfaces.png) |
| **`macos`** | **Glacier Indigo & Platinum** | Cool Brushed Liquid Platinum Silver & Glacier Steel-Indigo | Cool indigo & silver | [`macos.png`](./macos.png) |
| **`watchos`** | **Volt Lime & Acid Citrus** | Electric Volt Lime Green & Bright Acid Citrus-Yellow | Vibrant neon-lime & citrus | [`watchos.png`](./watchos.png) |
| **`visionos`** | **Aurora Opal & Periwinkle** | Luminous Lavender-Periwinkle, Moonstone White & Holographic Blush | Pastel periwinkle-opal halo | [`visionos.png`](./visionos.png) |
| **`feel`** | **Crimson Cherry & Ruby** | Deep Cherry Crimson & Glowing Ruby-Scarlet Red | Deep luminous ruby-crimson | [`feel.png`](./feel.png) |
| **`delight`** | **Liquid Gold & Champagne** | 24K Liquid Gold, Warm Honey-Amber & Sparkling Champagne Crystal | Radiant golden-amber | [`delight.png`](./delight.png) |
| **`optimize`** | **Solar Orange & Laser Cyan** | Blazing Solar-Flare Orange & Electric Laser-Cyan | Sharp dual-tone orange & cyan | [`optimize.png`](./optimize.png) |

---

## 6. Verification Checklist for New Icons

Before committing a new Lick icon:
- [ ] Run `sips -g pixelWidth -g pixelHeight -g hasAlpha assets/licks/<id>.png` → confirm `1024 × 1024`, `hasAlpha: yes`.
- [ ] Visually inspect on both dark (`#14161A`) and light (`#FFFFFF`) backgrounds to confirm zero white edge fringe and strong small-size readability.
- [ ] Add the new flavor to the **Official Flavor Registry** table above.
