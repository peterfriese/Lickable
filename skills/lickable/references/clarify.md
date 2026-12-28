# `lickable clarify` — Apple HIG Microcopy, VoiceOver & Localization Pass

Use `lickable clarify` to sharpen every visible and spoken word in a screen or flow — button titles, navigation titles, alerts, empty states, VoiceOver labels, and String Catalog localization hygiene.

> **Authoritative Apple Resource Routing:**
> 1. Load `swiftui-specialist` (localization reference) if installed. If `BRAND.md` declares a **Soul**, match its `clarify` voice guidance (`scripts/lickable soul show <id>`).
> 2. Consult Apple HIG: `developer.apple.com/tutorials/data/design/human-interface-guidelines/writing.md`, `alerts.md`, `action-sheets.md`, `inclusion.md`.

---

## The 6 Microcopy & Localization Checks

### 1. Verb-Specific Destructive & Confirmation Actions (`LK-K02`, `LK-M01`)
- Never label destructive or confirmation buttons `"OK"`, `"Yes"`, `"Confirm"`, or `"Submit"`.
- Always name the exact action and object: `"Delete Note"`, `"Discard Draft"`, `"Remove Member"`, `"Sign Out"`.
- Pair destructive buttons with `role: .destructive` and clear, non-blaming alert copy that states the consequence in ≤2 sentences.

### 2. Crisp Navigation & Tab Bar Titles (`LK-M02`)
- **Tab labels:** Strictly 1 concise noun (e.g., `"Library"`, `"Inbox"`, `"Activity"`, `"Search"` — never `"My Recent Activity"`).
- **Navigation titles:** Short, scannable nouns in Title Case (`"Settings"`, `"Accounts"`). Avoid redundant app names as the title on inner screens.
- **Section headers:** Concise, sentence-case or standard Apple-style labels without trailing colons (`"Notifications"`, not `"Notification Settings:"`).

### 3. Warm, Direct Empty States (`ContentUnavailableView`)
- Replace blank screens or corporate boilerplate (`"No records found in database."`) with calm, human copy:
  - Title: What's missing (`"No Bookmarks"`)
  - Description: One crisp sentence explaining how items appear here (`"Bookmarks you save while reading appear here."`)
  - Optional CTA button if the user can create the first item directly.
- Use `ContentUnavailableView.search(text: searchText)` for zero-result searches (`LK-K04`).

### 4. Error Messages That Help (Never Blame or Leak Internals)
- Never expose raw error codes, NSError domains, stack traces, or `"Something went wrong!"` with exclamation marks.
- Follow the 2-part Apple pattern: **What couldn't happen** + **What the user can do next** (e.g., `"Couldn't Sync Changes"` / `"Check your connection and try again. Your local edits are safe."`).

### 5. VoiceOver Spoken Clarity (`LK-X01`, `LK-M04`)
- Never include UI control types in `.accessibilityLabel` (write `"Favorite"`, NOT `"Favorite button"` or `"Star icon"` — VoiceOver appends the trait automatically).
- Separate static labels from dynamic state using `.accessibilityValue(...)` (e.g., label `"Battery"`, value `"82 percent"`).
- Give composite rows concise `.accessibilityElement(children: .combine)` reading order and named `.accessibilityAction(named:)` for secondary actions.

### 6. Localization & String Catalog Hygiene (`LK-M03`)
- Use literal `LocalizedStringResource` / `LocalizedStringKey` in `Text(...)` and `Button(...)` so Xcode String Catalogs (`.xcstrings`) extract every key automatically — avoid building UI copy by concatenating runtime `String` pieces.
- Avoid `.textCase(.uppercase)` on localized copy where capitalization rules vary by language (e.g., German, Turkish).
- Use Swift's `.formatted(.list(type: .and))`, `.formatted(.currency(...))`, `.formatted(.dateTime...)`, and String Catalog pluralization (`^[%lld item](inflect: true)`) instead of manual English `"s"` string hacks.
