#!/usr/bin/env bash
# Remove omarchy-koreader-theme and restore KOReader settings.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_NAME="omarchy-theme.koplugin"
HOOK_NAME="50-koreader.sh"
KEEP_SETTINGS=0

for arg in "$@"; do
    case "$arg" in
        --keep-settings) KEEP_SETTINGS=1 ;;
        -h|--help)
            printf 'Usage: %s [--keep-settings]\n' "${BASH_SOURCE[0]}"
            exit 0
            ;;
        *) printf 'error: unknown argument: %s\n' "$arg" >&2; exit 2 ;;
    esac
done

info() { printf '%s\n' "$*"; }
die() { printf 'error: %s\n' "$*" >&2; exit 1; }

find_ko_data() {
    if [[ -n ${KOREADER_DATA_DIR:-} ]]; then
        printf '%s' "$KOREADER_DATA_DIR"
        return
    fi
    local candidates=(
        "$HOME/.config/koreader"
        "$HOME/.var/app/rocks.koreader.KOReader/config/koreader"
        "$HOME/.var/app/org.koreader.KOReader/config/koreader"
    )
    local dir
    for dir in "${candidates[@]}"; do
        if [[ -d $dir ]]; then
            printf '%s' "$dir"
            return
        fi
    done
    printf '%s' "$HOME/.config/koreader"
}

KO_DATA="$(find_ko_data)"
HOOK_DIR="${OMARCHY_HOOK_DIR:-$HOME/.config/omarchy/hooks/theme-set.d}"
STATE_FILE="$KO_DATA/omarchy-theme.state"
SETTINGS="$KO_DATA/settings.reader.lua"

[[ -n ${HOME:-} ]] || die "HOME is not set"
[[ -n $KO_DATA && $KO_DATA != "/" ]] || die "refusing unsafe KOReader data dir: '$KO_DATA'"
[[ -n $HOOK_DIR && $HOOK_DIR != "/" ]] || die "refusing unsafe hook dir: '$HOOK_DIR'"

prev_night_mode="false"
if [[ -f $STATE_FILE ]]; then
    prev_night_mode="$(sed -n 's/^prev_night_mode=//p' "$STATE_FILE" | head -1)"
    [[ -n $prev_night_mode ]] || prev_night_mode="false"
fi

# --- Files ------------------------------------------------------------------
if [[ -d $KO_DATA/plugins/$PLUGIN_NAME ]]; then
    rm -rf "$KO_DATA/plugins/$PLUGIN_NAME"
    info "removed plugin: $KO_DATA/plugins/$PLUGIN_NAME"
fi
if [[ -f $HOOK_DIR/$HOOK_NAME ]]; then
    rm -f "$HOOK_DIR/$HOOK_NAME"
    info "removed hook:   $HOOK_DIR/$HOOK_NAME"
fi
rm -f "$KO_DATA/omarchy-theme.json" "$STATE_FILE"
info "removed generated palette and state"

[[ $KEEP_SETTINGS -eq 1 ]] && exit 0

# --- Settings ---------------------------------------------------------------
[[ -f $SETTINGS ]] || exit 0

backup="$SETTINGS.bak.$(date +%Y-%m-%d-%H%M%S)"
[[ -e $backup ]] && backup="$backup.$$"
umask 077
cp -a "$SETTINGS" "$backup"
chmod 600 "$backup" 2>/dev/null || true
info "backup:          $backup"

# Drop plugin-owned keys and the page background the plugin wrote.
sed -i -E '/^[[:space:]]*\["omarchy_theme_[A-Za-z0-9_]*"\][[:space:]]*=.*$/d' "$SETTINGS"
sed -i -E '/^[[:space:]]*\["cre_background_color"\][[:space:]]*=.*$/d' "$SETTINGS"

# Restore the night mode value that existed before the first apply.
if [[ $prev_night_mode == "true" ]]; then
    if grep -qE '^[[:space:]]*\["night_mode"\]' "$SETTINGS"; then
        sed -i -E 's/^([[:space:]]*\["night_mode"\][[:space:]]*=[[:space:]]*).*/\1true,/' "$SETTINGS"
    else
        sed -i '0,/^return \{/s//return {\n    ["night_mode"] = true,/' "$SETTINGS"
    fi
    info "restored night_mode = true"
fi

info "done. Restart KOReader."
