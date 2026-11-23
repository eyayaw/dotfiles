#!/usr/bin/env bash
set -euo pipefail

fonts_dir="${FONTS_DIR:-$HOME/Library/Fonts}"
monolisa_dir="${MONOLISA_DIR:-$HOME/Documents/Backups/purchases/MonoLisa}"
berkeley_dir="${BERKELEY_DIR:-$HOME/Documents/Backups/purchases/Berkeley-Mono}"
monolisa_patcher_dir="${MONOLISA_PATCHER_DIR:-/tmp/monolisa-nerdfont-patch}"
nf_cache_dir="${NERD_FONTS_CACHE_DIR:-$HOME/.cache/nerd-fonts}"
nf_zip="$nf_cache_dir/FontPatcher.zip"
nf_dir="$nf_cache_dir/FontPatcher"
nf_script="$nf_dir/font-patcher"

mkdir -p "$fonts_dir"

if ! command -v fontforge >/dev/null 2>&1; then
  brew install fontforge
fi

#--- Patch MonoLisa ---#
[[ -d "$monolisa_dir/ttf" ]] || { echo "Missing: $monolisa_dir/ttf" >&2; exit 1; }
if [[ -d "$monolisa_patcher_dir/.git" ]]; then
  git -C "$monolisa_patcher_dir" pull --ff-only
else
  rm -rf "$monolisa_patcher_dir"
  git clone --depth 1 "https://github.com/daylinmorgan/monolisa-nerdfont-patch.git" "$monolisa_patcher_dir"
fi
(
  cd "$monolisa_patcher_dir"
  ./patch-monolisa -f "$monolisa_dir/ttf" -c
)
cp "$monolisa_patcher_dir"/patched/ttf/*.ttf "$fonts_dir"/

#--- Patch Berkeley Mono ---#
[[ -d "$berkeley_dir/ttf" ]] || { echo "Missing: $berkeley_dir/ttf" >&2; exit 1; }
mkdir -p "$nf_cache_dir" "$berkeley_dir/ttf/patched"
if [[ ! -f "$nf_script" ]]; then
  curl -fsSL -o "$nf_zip" "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FontPatcher.zip"
  rm -rf "$nf_dir"
  unzip -qo "$nf_zip" -d "$nf_dir"
fi
for font in "$berkeley_dir"/ttf/*.ttf; do
  fontforge -script "$nf_script" "$font" --complete --mono --adjust-line-height --outputdir "$berkeley_dir/ttf/patched"
done
cp "$berkeley_dir"/ttf/patched/*.ttf "$fonts_dir"/

command -v fc-cache >/dev/null 2>&1 && fc-cache -f -v
