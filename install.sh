#!/usr/bin/env bash
# Install omarchy-koreader-theme: KOReader plugin + Omarchy theme-set hook.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_NAME="omarchy-theme.koplugin"
HOOK_NAME="50-koreader.sh"

info() { printf '%s\n' "$*"; }
warn() { printf 'warning: %s\n' "$*" >&2; }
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
STATE_DIR="${KOREADER_STATE_DIR:-$HOME/.local/state/omarchy/current}"

[[ -n ${HOME:-} ]] || die "HOME is not set"
[[ -n $KO_DATA && $KO_DATA != "/" ]] || die "refusing unsafe KOReader data dir: '$KO_DATA'"
[[ -n $HOOK_DIR && $HOOK_DIR != "/" ]] || die "refusing unsafe hook dir: '$HOOK_DIR'"

[[ -f $REPO_DIR/plugin/$PLUGIN_NAME/main.lua ]] || die "plugin sources not found next to install.sh"

info "KOReader data dir: $KO_DATA"
mkdir -p "$KO_DATA/plugins" "$HOOK_DIR"

# --- Plugin (atomic-ish swap, idempotent) -----------------------------------
tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT
cp -a "$REPO_DIR/plugin/$PLUGIN_NAME" "$tmp_dir/"
target="$KO_DATA/plugins/$PLUGIN_NAME"
if [[ -e $target ]]; then
    rm -rf "$target.old"
    mv "$target" "$target.old"
fi
mv "$tmp_dir/$PLUGIN_NAME" "$target"
rm -rf "$target.old"
info "installed plugin: $target"

# --- Hook -------------------------------------------------------------------
install -m 0755 "$REPO_DIR/theme-set.d/$HOOK_NAME" "$HOOK_DIR/$HOOK_NAME"
info "installed hook:   $HOOK_DIR/$HOOK_NAME"

# --- Generate the palette once ---------------------------------------------
if ! command -v jq >/dev/null 2>&1; then
    warn "jq not found: the hook will not generate omarchy-theme.json."
    warn "KOReader will use the colors.toml fallback until jq is installed."
    exit 0
fi

theme_name=""
if [[ -f $STATE_DIR/theme.name ]]; then
    theme_name="$(cat "$STATE_DIR/theme.name")"
fi

if KOREADER_DATA_DIR="$KO_DATA" KOREADER_STATE_DIR="$STATE_DIR" \
    "$HOOK_DIR/$HOOK_NAME" "$theme_name"; then
    info "generated palette: $KO_DATA/omarchy-theme.json"
else
    warn "hook did not generate a palette; the plugin will use colors.toml"
fi

info "done. Restart KOReader and open a book."
