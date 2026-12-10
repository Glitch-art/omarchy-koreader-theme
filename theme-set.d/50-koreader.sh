#!/bin/bash
# 50-koreader.sh — sync the active Omarchy palette to KOReader.
#
# Runs on every `omarchy theme set` with the theme slug in $1.
# Writes $KO_DATA/omarchy-theme.json atomically; the KOReader plugin
# (omarchy-theme.koplugin) reads it and watches theme.generation.
#
# This hook never fails the theme switch: errors go to stderr and exit 0.
# It is part of omarchy-koreader-theme.

set -u

KO_DATA="${KOREADER_DATA_DIR:-$HOME/.config/koreader}"
[[ -d $KO_DATA ]] || exit 0

STATE_DIR="${KOREADER_STATE_DIR:-$HOME/.local/state/omarchy/current}"
COLORS="${KOREADER_COLORS_FILE:-$STATE_DIR/theme/colors.toml}"
[[ -f $COLORS ]] || exit 0

if ! command -v jq >/dev/null 2>&1; then
  echo "50-koreader.sh: jq not found, skipping" >&2
  exit 0
fi

THEME_NAME="${1:-}"
if [[ -z $THEME_NAME ]]; then
  THEME_NAME="$(cat "$STATE_DIR/theme.name" 2>/dev/null || echo manual)"
fi
GENERATION="$(cat "$STATE_DIR/theme.generation" 2>/dev/null || true)"

# Resolve aliases and mode exactly like the Omarchy templates do.
THEME_COLOR_BIN="${KOREADER_THEME_COLOR_BIN:-omarchy-theme-color}"
declare -A C=()
if command -v "$THEME_COLOR_BIN" >/dev/null 2>&1; then
  while IFS=$'\t' read -r key value; do
    [[ -n $key && -n $value ]] && C["$key"]="$value"
  done < <("$THEME_COLOR_BIN" --file "$COLORS" --all 2>/dev/null || true)
fi

# Fallback for tests or non-Omarchy environments: a minimal TOML reader.
if [[ ${#C[@]} -eq 0 ]]; then
  while IFS=$'\t' read -r key value; do
    [[ -n $key && -n $value ]] && C["$key"]="$value"
  done < <(awk '
    /^[[:space:]]*[A-Za-z0-9_]+[[:space:]]*=/ {
      key = $0
      sub(/[[:space:]]*=.*/, "", key)
      gsub(/[[:space:]]/, "", key)
      value = $0
      sub(/^[^=]*=[[:space:]]*/, "", value)
      sub(/[[:space:]]+#.*$/, "", value)
      gsub(/^"|"$/, "", value)
      if (key != "" && value != "") print key "\t" value
    }' "$COLORS")
fi

[[ ${#C[@]} -gt 0 ]] || exit 0

tmp="$(mktemp "$KO_DATA/.omarchy-theme.json.XXXXXX")" || exit 0
trap 'rm -f "$tmp"' EXIT

if jq -n \
  --arg name "$THEME_NAME" \
  --arg mode "${C[mode]:-${C[theme_type]:-}}" \
  --arg paper "${C[background]:-}" \
  --arg ink "${C[foreground]:-}" \
  --arg muted "${C[muted]:-}" \
  --arg accent "${C[accent]:-}" \
  --arg selection "${C[selection]:-${C[selection_background]:-}}" \
  --arg selection_foreground "${C[selection_foreground]:-}" \
  --arg dark_background "${C[dark_background]:-}" \
  --arg lighter_background "${C[lighter_background]:-}" \
  --arg darker_background "${C[darker_background]:-}" \
  --arg generation "$GENERATION" \
  '{name:$name, mode:$mode, paper:$paper, ink:$ink, muted:$muted,
    accent:$accent, selection:$selection, selection_foreground:$selection_foreground,
    dark_background:$dark_background, lighter_background:$lighter_background,
    darker_background:$darker_background, generation:$generation}
   | with_entries(select(.value != ""))' >"$tmp"; then
  mv "$tmp" "$KO_DATA/omarchy-theme.json"
  trap - EXIT
else
  echo "50-koreader.sh: could not build palette JSON" >&2
fi

exit 0
