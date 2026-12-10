#!/usr/bin/env bash
# Integration tests for theme-set.d/50-koreader.sh.
# Never touches the real KOReader data dir: everything is under a temp dir.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOOK="$ROOT/theme-set.d/50-koreader.sh"
FIXTURES="$ROOT/tests/fixtures"

passed=0
failed=0

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

ok()   { passed=$((passed + 1)); printf 'ok   %s\n' "$1"; }
fail() { failed=$((failed + 1)); printf 'FAIL %s\n     %s\n' "$1" "${2:-}"; }

run_hook() {
    local case_dir="$1" fixture="$2" theme="$3" colorbin="$4" generation="${5:-}"
    local data="$case_dir/data" state="$case_dir/state"
    mkdir -p "$data" "$state"
    [[ -n $generation ]] && printf '%s\n' "$generation" > "$state/theme.generation"
    KOREADER_DATA_DIR="$data" \
    KOREADER_COLORS_FILE="$fixture" \
    KOREADER_STATE_DIR="$state" \
    KOREADER_THEME_COLOR_BIN="$colorbin" \
        bash "$HOOK" "$theme"
    printf '%s' "$data/omarchy-theme.json"
}

jq_value() {
    jq -r "$2" "$1"
}

check_case() {
    local name="$1" fixture="$2" theme="$3" colorbin="$4" paper="$5" ink="$6" mode="$7" generation="${8:-}"
    local dir="$work/$name"
    mkdir -p "$dir"
    local json
    json="$(run_hook "$dir" "$fixture" "$theme" "$colorbin" "$generation")"
    if [[ ! -f $json ]]; then
        fail "$name" "JSON not generated"
        return
    fi
    local got_paper got_ink got_mode got_gen
    got_paper="$(jq_value "$json" .paper)"
    got_ink="$(jq_value "$json" .ink)"
    got_mode="$(jq_value "$json" .mode)"
    if [[ $got_paper == "$paper" && $got_ink == "$ink" && $got_mode == "$mode" ]]; then
        ok "$name (paper=$got_paper ink=$got_ink mode=$got_mode)"
    else
        fail "$name" "got paper=$got_paper ink=$got_ink mode=$got_mode"
    fi
    if [[ -n $generation ]]; then
        got_gen="$(jq_value "$json" .generation)"
        if [[ $got_gen == "$generation" ]]; then
            ok "$name generation"
        else
            fail "$name generation" "got $got_gen"
        fi
    fi
}

# awk fallback (hide omarchy-theme-color on purpose)
check_case "lupine-awk"   "$FIXTURES/lupine.toml"      lupine      /nonexistent    "#fafafa" "#212121" "light"
check_case "tokyo-awk"    "$FIXTURES/tokyo-night.toml" tokyo-night /nonexistent    "#1a1b26" "#a9b1d6" "dark"

# Real omarchy-theme-color, when present
if command -v omarchy-theme-color >/dev/null 2>&1; then
    check_case "lupine-real"   "$FIXTURES/lupine.toml"      lupine      omarchy-theme-color "#fafafa" "#212121" "light"
    check_case "tokyo-real"    "$FIXTURES/tokyo-night.toml" tokyo-night omarchy-theme-color "#1a1b26" "#a9b1d6" "dark"
fi

# Generation is propagated
check_case "generation" "$FIXTURES/lupine.toml" lupine /nonexistent "#fafafa" "#212121" "light" "abc-123"

# Missing colors file: exit 0, no output
dir="$work/missing"
mkdir -p "$dir/data"
set +e
KOREADER_DATA_DIR="$dir/data" KOREADER_COLORS_FILE="$dir/nope.toml" \
KOREADER_STATE_DIR="$dir/state" KOREADER_THEME_COLOR_BIN=/nonexistent \
    bash "$HOOK" broken >/dev/null 2>&1
rc=$?
set -e
if [[ $rc -eq 0 && ! -f $dir/data/omarchy-theme.json ]]; then
    ok "missing colors file is a no-op"
else
    fail "missing colors file" "rc=$rc"
fi

# Missing KOReader dir: exit 0
dir="$work/no-ko"
mkdir -p "$dir"
set +e
KOREADER_DATA_DIR="$dir/data" KOREADER_COLORS_FILE="$FIXTURES/lupine.toml" \
KOREADER_STATE_DIR="$dir" KOREADER_THEME_COLOR_BIN=/nonexistent \
    bash "$HOOK" lupine >/dev/null 2>&1
rc=$?
set -e
if [[ $rc -eq 0 && ! -d $dir/data ]]; then
    ok "missing KOReader dir is a no-op"
else
    fail "missing KOReader dir" "rc=$rc"
fi

# Theme names with quotes/backslashes must still produce valid JSON
dir="$work/escaping"
mkdir -p "$dir/data"
weird='evil"name\back$slash'
KOREADER_DATA_DIR="$dir/data" KOREADER_COLORS_FILE="$FIXTURES/lupine.toml" \
KOREADER_STATE_DIR="$dir/state" KOREADER_THEME_COLOR_BIN=/nonexistent \
    bash "$HOOK" "$weird" >/dev/null 2>&1
if jq -e --arg name "$weird" '.name == $name' "$dir/data/omarchy-theme.json" >/dev/null 2>&1; then
    ok "theme name is JSON-escaped"
else
    fail "theme name escaping" "invalid JSON or wrong name"
fi

printf '\n%d passed, %d failed\n' "$passed" "$failed"
[[ $failed -eq 0 ]]
