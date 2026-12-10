#!/usr/bin/env bash
# Generate a KOReader AppStore zip: <name>.koplugin/ at the archive root.
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PLUGIN_NAME="omarchy-theme.koplugin"
OUT="${OUTPUT_DIR:-$REPO_DIR/dist}"
ZIP="$OUT/$PLUGIN_NAME.zip"

mkdir -p "$OUT"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

mkdir -p "$work/$PLUGIN_NAME"
cp -a "$REPO_DIR/plugin/$PLUGIN_NAME/." "$work/$PLUGIN_NAME/"
cp "$REPO_DIR/LICENSE" "$work/$PLUGIN_NAME/LICENSE"
cp "$REPO_DIR/README.md" "$work/$PLUGIN_NAME/README.md"

# Never ship tests, hooks or docs inside the plugin.
rm -rf "$work/$PLUGIN_NAME"/tests "$work/$PLUGIN_NAME"/theme-set.d

rm -f "$ZIP"
(
    cd "$work"
    zip -qr "$ZIP" "$PLUGIN_NAME"
)

if unzip -l "$ZIP" | grep -qE 'tests/|theme-set\.d/'; then
    echo "error: package contains non-plugin files" >&2
    exit 1
fi

echo "built $ZIP"
