#!/usr/bin/env bash
set -euo pipefail

mkdir -p ~/.cache/magicWallpapers

KAWASE_BIN="${KAWASE_BIN:-$HOME/kawase-blur/result/bin/kawase-blur}"

magick "$1" \
  -gravity Center \
  -resize "1280x1024^" \
  -extent "1280x1024" \
  -colorspace sRGB \
  -flip \
  rgba:- \
| "$KAWASE_BIN" \
    --width 1280 \
    --height 1024 \
    --passes 3 \
    --offset 2.5 \
    --bright 0.8172 \
    --sat 1.1696 \
    --contrast 0.92 \
| magick -size 1280x1024 -depth 8 rgba:- \
    -colorspace sRGB \
    -flip \
    ~/.cache/magicWallpapers/bg-blur.png
