#!/usr/bin/env bash
# swiftui-audit-scan.sh — Zero-dependency deterministic SwiftUI canonical audit scanner for Lickable.
# Scans Swift source files for concrete non-canonical iOS 26/27 / SwiftUI patterns.
# Compatible with macOS BSD and Linux GNU userlands (bash + awk + find).

set -euo pipefail

FORMAT="markdown"
MIN_SEVERITY="info"
STRICT=0
INCLUDE_TESTS=0
SELF_TEST=0
TARGET=""

usage() {
  cat <<'EOF'
Usage: swiftui-audit-scan.sh [options] <path>
       swiftui-audit-scan.sh --self-test

Options:
  --format <markdown|json>    Output format (default: markdown)
  --severity <error|warn|info> Minimum severity to report (default: info)
  --strict                    Exit 1 if any error-level findings are detected
  --include-tests             Include *Tests.swift and Tests/ directories
  --self-test                 Run built-in positive/negative SwiftUI snippet self-test
  -h, --help                  Show this help message

Inline suppression:
  Append `// lickable:ignore` or `// lickable:ignore LK-S01` to a line to document
  an intentional BRAND.md Signature Moment exception.
EOF
}

while [ $# -gt 0 ]; do
  case "$1" in
    --format)
      shift
      [ $# -gt 0 ] || { echo "Error: --format requires an argument" >&2; exit 2; }
      FORMAT="$1"
      ;;
    --severity)
      shift
      [ $# -gt 0 ] || { echo "Error: --severity requires an argument" >&2; exit 2; }
      MIN_SEVERITY="$1"
      ;;
    --strict)
      STRICT=1
      ;;
    --include-tests)
      INCLUDE_TESTS=1
      ;;
    --self-test)
      SELF_TEST=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      echo "Error: Unknown option '$1'" >&2
      usage >&2
      exit 2
      ;;
    *)
      if [ -z "$TARGET" ]; then
        TARGET="$1"
      else
        echo "Error: Unexpected extra argument '$1'" >&2
        exit 2
      fi
      ;;
  esac
  shift
done

case "$FORMAT" in
  markdown|json) ;;
  *) echo "Error: --format must be 'markdown' or 'json'" >&2; exit 2 ;;
esac

case "$MIN_SEVERITY" in
  error|warn|info) ;;
  *) echo "Error: --severity must be 'error', 'warn', or 'info'" >&2; exit 2 ;;
esac

run_scan() {
  local target_path="$1"
  local format="$2"
  local min_sev="$3"
  local include_tests="$4"
  local strict="$5"

  if [ ! -e "$target_path" ]; then
    echo "Error: Target path '$target_path' does not exist." >&2
    return 2
  fi

  local file_list_tmp
  file_list_tmp="$(mktemp)"

  if [ -f "$target_path" ]; then
    printf '%s\n' "$target_path" > "$file_list_tmp"
  else
    find "$target_path" \
      \( -name ".git" -o -name ".build" -o -name "DerivedData" -o -name "Pods" -o -name "Carthage" -o -name "SourcePackages" -o -name "node_modules" \) -prune -o \
      -type f -name "*.swift" -print | sort > "$file_list_tmp"
  fi

  if [ "$include_tests" -eq 0 ]; then
    local filtered_tmp
    filtered_tmp="$(mktemp)"
    awk '
      $0 ~ /(^|\/)(Tests|UITests|Preview Content)\// { next }
      $0 ~ /(Tests|UITests)\.swift$/ { next }
      { print }
    ' "$file_list_tmp" > "$filtered_tmp"
    mv "$filtered_tmp" "$file_list_tmp"
  fi

  local file_count
  file_count="$(wc -l < "$file_list_tmp" | tr -d '[:space:]')"

  local findings_tmp
  findings_tmp="$(mktemp)"

  if [ "$file_count" -gt 0 ]; then
    while IFS= read -r swift_file; do
      [ -n "$swift_file" ] || continue
      awk -v relpath="$swift_file" -v min_sev="$min_sev" '
        function sev_rank(s) {
          if (s == "error") return 3
          if (s == "warn") return 2
          return 1
        }
        function is_ignored(line, rule_id) {
          if (line ~ /\/\/[[:space:]]*lickable:ignore([[:space:]]|$)/) {
            if (line ~ /\/\/[[:space:]]*lickable:ignore[[:space:]]+LK-S[0-9]+/) {
              return (index(line, rule_id) > 0)
            }
            return 1
          }
          return 0
        }
        function emit(rule_id, sev, title, fix, raw_line) {
          if (sev_rank(sev) < sev_rank(min_sev)) return
          if (is_ignored(raw_line, rule_id)) return
          snippet = raw_line
          gsub(/^[[:space:]]+/, "", snippet)
          gsub(/[[:space:]]+$/, "", snippet)
          gsub(/\t/, " ", snippet)
          if (length(snippet) > 120) {
            snippet = substr(snippet, 1, 117) "..."
          }
          printf "%s\t%s\t%s\t%d\t%s\t%s\t%s\n", rule_id, sev, relpath, NR, title, snippet, fix
        }
        {
          line = $0
          # Skip pure single-line comment lines
          if (line ~ /^[[:space:]]*\/\//) next

          # LK-S01: .scrollContentBackground(.hidden)
          if (line ~ /\.scrollContentBackground[[:space:]]*\([[:space:]]*\.hidden[[:space:]]*\)/) {
            emit("LK-S01", "error", "Stripped list/form semantic background", "Remove .scrollContentBackground(.hidden) and rely on semantic List(.insetGrouped)/Form surfaces unless documented in BRAND.md.", line)
          }

          # LK-S02: Floating keyboard toolbar
          if (line ~ /ToolbarItemGroup[[:space:]]*\([[:space:]]*placement:[[:space:]]*\.keyboard/) {
            emit("LK-S02", "error", "Floating keyboard toolbar pill", "Prefer .scrollDismissesKeyboard(.interactively), .submitLabel, and canonical top-bar .confirmationAction to avoid iOS 26/27 keyboard collisions.", line)
          }

          # LK-S03: Legacy UIScreen.main / UIDevice / interfaceOrientation branching
          if (line ~ /UIScreen\.main|UIDevice\.current\.(userInterfaceIdiom|orientation)|statusBarOrientation|\binterfaceOrientation\b/) {
            emit("LK-S03", "error", "Legacy shared-state device/screen branching", "Use horizontalSizeClass, displayScale, AnyLayout, ViewThatFits, or container geometry for continuous Duo/iPad resizability.", line)
          }

          # LK-S04: Fixed font size ignoring Dynamic Type
          if (line ~ /\.system[[:space:]]*\([[:space:]]*size:/) {
            emit("LK-S04", "error", "Fixed font size ignores Dynamic Type", "Replace .system(size:) with semantic text styles (.body, .headline, .subheadline) or Font.custom(_:size:relativeTo:).", line)
          }

          # LK-S05: Undersized .caption2 text style
          if (line ~ /\.font[[:space:]]*\([[:space:]]*\.caption2([^[:alnum:]_]|$)/) {
            emit("LK-S05", "warn", "Undersized .caption2 typography", "Avoid .caption2 on controls or primary metadata; prefer .footnote, .caption, or .subheadline for legibility.", line)
          }

          # LK-S06: .buttonStyle(.plain)
          if (line ~ /\.buttonStyle[[:space:]]*\([[:space:]]*\.plain[[:space:]]*\)/) {
            emit("LK-S06", "warn", "Plain button style may strip list highlight or hit target", "Inside Lists prefer standard Button/NavigationLink rows; if intentional, ensure .contentShape(Rectangle()) and >=44pt targets.", line)
          }

          # LK-S07: Pre-enclosed SF Symbols (*.circle / *.square)
          if (line ~ /(systemName|systemImage)[[:space:]]*:[[:space:]]*"[^"]*\.(circle|square)(\.fill)?"/) {
            emit("LK-S07", "warn", "Pre-enclosed SF Symbol (.circle/.square)", "Use bare SF Symbols (e.g., plus, xmark, ellipsis) inside Liquid Glass or circular toolbar buttons to avoid double encapsulation.", line)
          }

          # LK-S08: .safeAreaInset usage
          if (line ~ /\.safeAreaInset[[:space:]]*\(/) {
            emit("LK-S08", "info", "Custom safeAreaInset chrome", "Verify this is not a pinned bottom Save bar inside a sheet; sheets should use canonical top-bar .confirmationAction/.cancellationAction.", line)
          }

          # LK-S09: Legacy UIKit feedback generators
          if (line ~ /UI(Notification|Impact|Selection)FeedbackGenerator/) {
            emit("LK-S09", "warn", "Legacy UIKit haptic feedback generator", "Migrate to declarative SwiftUI .sensoryFeedback(..., trigger:).", line)
          }

          # LK-S10: Legacy AnimatablePair
          if (line ~ /(^|[^[:alnum:]_])AnimatablePair([^[:alnum:]_]|$)/) {
            emit("LK-S10", "warn", "Legacy AnimatablePair boilerplate", "Prefer SwiftUI @Animatable macro (with @AnimatableIgnored on non-interpolated properties) on iOS 26/27 targets.", line)
          }

          # LK-S11: Index-keyed ForEach with enumerated()
          if (line ~ /ForEach[[:space:]]*\(.*enumerated[[:space:]]*\(\)/) {
            emit("LK-S11", "error", "Index-keyed ForEach via enumerated()", "Conform models to Identifiable with stable persistent IDs instead of Array(...enumerated()) offsets.", line)
          }

          # LK-S12: Hardcoded hex or literal RGB surface color
          if (line ~ /Color[[:space:]]*\([[:space:]]*(hex[[:space:]]*:|red[[:space:]]*:)|#[0-9A-Fa-f]{6}([0-9A-Fa-f]{2})?([^0-9A-Fa-f]|$)/) {
            emit("LK-S12", "warn", "Hardcoded hex/RGB color literal", "Use semantic system colors (Color(.systemBackground), .primary, .tint) or Asset Catalog colors tuned for Light/Dark/High Contrast.", line)
          }

          # LK-S13: Hardcoded bezel / Dynamic Island / home-indicator offsets
          if (line ~ /\.padding[[:space:]]*\([[:space:]]*\.(bottom|top)[[:space:]]*,[[:space:]]*(34|47|54|59)([^0-9]|$)|\.offset[[:space:]]*\([[:space:]]*y:[[:space:]]*-?(34|47|54|59)([^0-9]|$)/) {
            emit("LK-S13", "warn", "Hardcoded bezel/home-indicator offset", "Respect safe areas automatically instead of hardcoding device-specific top/bottom point offsets.", line)
          }

          # LK-S14: Custom matchedGeometryEffect control check
          if (line ~ /\.matchedGeometryEffect[[:space:]]*\(/) {
            emit("LK-S14", "info", "matchedGeometryEffect usage", "Verify this is not rebuilding a native Picker(.segmented) or TabView control.", line)
          }

          # LK-S15: GeometryReader usage check
          if (line ~ /(^|[^[:alnum:]_])GeometryReader([^[:alnum:]_]|$)/) {
            emit("LK-S15", "warn", "GeometryReader layout usage", "Verify this is not rebuilding ProgressView(value:) or breaking intrinsic row height; prefer AnyLayout, ViewThatFits, containerRelativeFrame, or onGeometryChange.", line)
          }

          # LK-S16: Potential invented chrome (inline Tip: footer or Offline badge)
          if (line ~ /(Text|Label)[[:space:]]*\([[:space:]]*"(Tip:|Offline)/) {
            emit("LK-S16", "warn", "Potential Restraint violation (invented Tip/Offline chrome)", "Check Restraint Rule: avoid inline Tip footers and global Offline badges on offline-first screens.", line)
          }
        }
      ' "$swift_file" >> "$findings_tmp"
    done < "$file_list_tmp"
  fi

  local err_count warn_count info_count total_count
  err_count="$(awk -F'\t' '$2=="error"{c++} END{print c+0}' "$findings_tmp")"
  warn_count="$(awk -F'\t' '$2=="warn"{c++} END{print c+0}' "$findings_tmp")"
  info_count="$(awk -F'\t' '$2=="info"{c++} END{print c+0}' "$findings_tmp")"
  total_count=$((err_count + warn_count + info_count))

  if [ "$format" = "json" ]; then
    awk -F'\t' \
      -v target="$target_path" \
      -v files="$file_count" \
      -v errs="$err_count" \
      -v warns="$warn_count" \
      -v infos="$info_count" \
      '
      function json_escape(s) {
        gsub(/\\/, "\\\\", s)
        gsub(/"/, "\\\"", s)
        gsub(/\r/, "", s)
        gsub(/\t/, "\\t", s)
        return s
      }
      BEGIN {
        printf "{\n"
        printf "  \"scanner\": \"lickable-swiftui-audit\",\n"
        printf "  \"target\": \"%s\",\n", json_escape(target)
        printf "  \"summary\": {\n"
        printf "    \"filesScanned\": %d,\n", files + 0
        printf "    \"errors\": %d,\n", errs + 0
        printf "    \"warnings\": %d,\n", warns + 0
        printf "    \"info\": %d,\n", infos + 0
        printf "    \"total\": %d\n", (errs + warns + infos)
        printf "  },\n"
        printf "  \"findings\": ["
        first = 1
      }
      NF >= 7 {
        if (!first) printf ","
        first = 0
        printf "\n    {\"rule\":\"%s\",\"severity\":\"%s\",\"file\":\"%s\",\"line\":%d,\"title\":\"%s\",\"snippet\":\"%s\",\"fix\":\"%s\"}",
          json_escape($1), json_escape($2), json_escape($3), $4 + 0, json_escape($5), json_escape($6), json_escape($7)
      }
      END {
        if (!first) printf "\n  "
        printf "]\n}\n"
      }
    ' "$findings_tmp"
  else
    printf '# Lickable SwiftUI Static Audit\n\n'
    printf -- '- **Target:** `%s`\n' "$target_path"
    printf -- '- **Files scanned:** %d\n' "$file_count"
    printf -- '- **Findings:** %d total (`%d` error, `%d` warn, `%d` info)\n\n' "$total_count" "$err_count" "$warn_count" "$info_count"

    if [ "$total_count" -eq 0 ]; then
      printf 'No static anti-pattern findings detected. Proceed to live Simulator matrix verification.\n'
    else
      printf '| Rule | Severity | Location | Issue | Snippet |\n'
      printf '| :--- | :--- | :--- | :--- | :--- |\n'
      awk -F'\t' '
        function md_escape(s) {
          gsub(/\|/, "\\|", s)
          gsub(/`/, "'"'"'", s)
          return s
        }
        NF >= 7 {
          printf "| `%s` | **%s** | `%s:%s` | %s | `%s` |\n", $1, toupper($2), md_escape($3), $4, md_escape($5), md_escape($6)
        }
      ' "$findings_tmp"
      printf '\n### Remediation Notes\n\n'
      awk -F'\t' '
        NF >= 7 && !seen[$1]++ {
          printf "- **`%s`** (%s): %s\n", $1, $5, $7
        }
      ' "$findings_tmp"
    fi
  fi

  rm -f "$file_list_tmp" "$findings_tmp"

  if [ "$strict" -eq 1 ] && [ "$err_count" -gt 0 ]; then
    return 1
  fi
  return 0
}

_SELF_TEST_TMP_DIR=""

run_self_test() {
  _SELF_TEST_TMP_DIR="$(mktemp -d)"
  trap 'if [ -n "${_SELF_TEST_TMP_DIR:-}" ]; then rm -rf "$_SELF_TEST_TMP_DIR"; fi' EXIT
  local tmp_dir="$_SELF_TEST_TMP_DIR"

  cat > "$tmp_dir/ViolationsView.swift" <<'EOF'
import SwiftUI

struct ViolationsView: View {
    @Namespace private var ns
    let items = ["One", "Two"]

    var body: some View {
        List {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                Button(item) {
                    UINotificationFeedbackGenerator().notificationOccurred(.success)
                }
                .buttonStyle(.plain)
                .font(.system(size: 13))
            }
            Text("Tip: Swipe left to archive — Got it")
                .font(.caption2)
        }
        .scrollContentBackground(.hidden)
        .background(Color(hex: "#F8F5F0"))
        .padding(.bottom, 34)
        .safeAreaInset(edge: .bottom) {
            GeometryReader { geo in
                Capsule()
                    .matchedGeometryEffect(id: "pill", in: ns)
                    .frame(width: min(geo.size.width, UIScreen.main.bounds.width))
            }
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Button("Done") {}
            }
            ToolbarItem {
                Image(systemName: "plus.circle.fill")
            }
        }
    }
}

struct LegacyAnim: Animatable {
    var animatableData: AnimatablePair<CGFloat, CGFloat>
}
EOF

  cat > "$tmp_dir/CanonicalView.swift" <<'EOF'
import SwiftUI

struct BookItem: Identifiable {
    let id: UUID
    let title: String
}

struct CanonicalView: View {
    let books: [BookItem]
    @State private var saveCount = 0

    // Comments mentioning .scrollContentBackground(.hidden) and UIScreen.main must be ignored.
    var body: some View {
        List(books) { book in
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "book")
                VStack(alignment: .leading, spacing: 4) {
                    Text(book.title)
                        .font(.headline)
                    Text("Reading")
                        .font(.footnote)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollDismissesKeyboard(.interactively)
        .sensoryFeedback(.success, trigger: saveCount)
        .background(Color(hex: "#111111")) // lickable:ignore LK-S12
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Save", systemImage: "checkmark") {
                    saveCount += 1
                }
            }
        }
    }
}
EOF

  echo "Running Lickable swiftui-audit-scan.sh self-test..."

  local v_json c_json
  v_json="$(run_scan "$tmp_dir/ViolationsView.swift" "json" "info" 0 0)"
  c_json="$(run_scan "$tmp_dir/CanonicalView.swift" "json" "info" 0 0)"

  local expected_rules="LK-S01 LK-S02 LK-S03 LK-S04 LK-S05 LK-S06 LK-S07 LK-S08 LK-S09 LK-S10 LK-S11 LK-S12 LK-S13 LK-S14 LK-S15 LK-S16"
  local missing=""
  local rule
  for rule in $expected_rules; do
    if ! printf '%s\n' "$v_json" | grep -q "\"rule\":\"$rule\""; then
      missing="$missing $rule"
    fi
  done

  if [ -n "$missing" ]; then
    echo "SELF-TEST FAILED: Missing expected rule detections:$missing" >&2
    printf '%s\n' "$v_json" >&2
    return 1
  fi

  if ! printf '%s\n' "$c_json" | grep -q '"total": 0'; then
    echo "SELF-TEST FAILED: CanonicalView.swift should report 0 findings." >&2
    printf '%s\n' "$c_json" >&2
    return 1
  fi

  # Verify --strict exits 1 on ViolationsView.swift
  if run_scan "$tmp_dir/ViolationsView.swift" "markdown" "error" 0 1 >/dev/null; then
    echo "SELF-TEST FAILED: --strict should exit non-zero on ViolationsView.swift." >&2
    return 1
  fi

  echo "SELF-TEST PASSED: All 16 rules (LK-S01..LK-S16) detected on ViolationsView.swift; 0 false positives on CanonicalView.swift (including comment & inline suppression); --strict exit code verified."
  return 0
}

if [ "$SELF_TEST" -eq 1 ]; then
  run_self_test
  exit $?
fi

if [ -z "$TARGET" ]; then
  echo "Error: Missing <path> argument." >&2
  usage >&2
  exit 2
fi

run_scan "$TARGET" "$FORMAT" "$MIN_SEVERITY" "$INCLUDE_TESTS" "$STRICT"
