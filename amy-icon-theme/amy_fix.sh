#!/usr/bin/env bash

# Script to reorganize Amy icon theme to FreeDesktop scalable layout
# Only uses SVGs, one folder per category
# Example: scalable/apps/*.svg, scalable/devices/*.svg

set -euo pipefail

THEME_NAME="Amy"

theme_dir="/usr/share/icons/Amy"

echo "Using theme directory: $theme_dir"

# Iterate over all top-level folders (apps, devices, applets, actions, etc)
for category in "$theme_dir"/*/; do
  # Only directories, skip index.theme or caches
  [ -d "$category" ] || continue
  category_name=$(basename "$category")

  # Skip known non-icon directories
  [[ "$category_name" =~ ^(\.icon-theme\.cache|icon-theme\.cache|index\.theme)$ ]] && continue

  # Create scalable/<category_name> folder
  target_dir="$theme_dir/scalable/$category_name"
  mkdir -p "$target_dir"
  echo "Created/ensured: $target_dir"

  # Find all SVGs in the category (recursive)
  shopt -s nullglob
  find "$category" -type f -iname "*.svg" | while read -r svg; do
    base=$(basename "$svg")
    dest="$target_dir/$base"

    # Remove stale link/file if exists
    [[ -e "$dest" || -L "$dest" ]] && rm -f "$dest"

    # Create relative symlink
    relpath=$(realpath --relative-to="$target_dir" "$svg")
    ln -s "$relpath" "$dest"
    echo "Linked $base -> $relpath"
  done
  shopt -u nullglob
done

# Extas
ln -s "$(realpath --relative-to="$theme_dir/scalable/apps" "$theme_dir/apps/32/vscode.svg")" "$theme_dir/scalable/apps/code-oss.svg"

# Fix ownership: you own all new symlinks
chmod -R 755 "$theme_dir/scalable"
