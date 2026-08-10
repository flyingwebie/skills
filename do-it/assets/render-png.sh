#!/usr/bin/env bash
# do-it/assets/render-png.sh — rasterise the SVG assets for publishing.
#
# The SVGs are the source. Medium, LinkedIn, and GitHub social cards all want
# raster, so this renders each one to a 2x PNG through headless Chrome — no
# extra toolchain, no ImageMagick, no Inkscape.
#
# Usage:
#   ./render-png.sh              render every .svg in this directory
#   ./render-png.sh workflow     render assets/workflow.svg only
#
# Output: <name>.png beside each source, at 2x device scale.
#
# Environment:
#   SCALE=3     device scale factor (default 2)
#   JPG=1       also write <name>.jpg (macOS sips; PNG stays the master)
#   QUALITY=88  JPEG quality 1-100 (default 88)

set -uo pipefail

HERE="$(cd "$(dirname "$0")" && pwd -P)"
SCALE="${SCALE:-2}"
JPG="${JPG:-0}"
QUALITY="${QUALITY:-88}"

CHROME=""
for candidate in \
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  "/Applications/Chromium.app/Contents/MacOS/Chromium" \
  "/Applications/Microsoft Edge.app/Contents/MacOS/Microsoft Edge" \
  "$(command -v google-chrome 2>/dev/null)" \
  "$(command -v chromium 2>/dev/null)" \
  "$(command -v chromium-browser 2>/dev/null)"
do
  [ -n "$candidate" ] && [ -x "$candidate" ] && { CHROME="$candidate"; break; }
done

if [ -z "$CHROME" ]; then
  echo "render-png: no Chrome/Chromium found — install one, or convert the SVGs with your own tool." >&2
  echo "render-png: the SVGs in $HERE are the source of truth and are complete without this step." >&2
  exit 2
fi

# Pull width/height off the root <svg>. Falls back to the viewBox.
svg_dim() {
  local file=$1 axis=$2
  local v
  v=$(sed -n 's/.*<svg[^>]*[[:space:]]'"$axis"'="\([0-9.]*\)".*/\1/p' "$file" | head -1)
  if [ -z "$v" ]; then
    local vb
    vb=$(sed -n 's/.*viewBox="\([^"]*\)".*/\1/p' "$file" | head -1)
    if [ "$axis" = width ]; then
      v=$(printf '%s\n' "$vb" | awk '{print $3}')
    else
      v=$(printf '%s\n' "$vb" | awk '{print $4}')
    fi
  fi
  printf '%s\n' "${v%%.*}"
}

render() {
  local svg=$1
  local base name w h tmp
  base=$(basename "$svg" .svg)
  w=$(svg_dim "$svg" width)
  h=$(svg_dim "$svg" height)
  if [ -z "$w" ] || [ -z "$h" ]; then
    echo "render-png: could not read dimensions from $svg — add width/height or a viewBox to the root <svg>" >&2
    return 1
  fi

  # Wrap in a page sized exactly to the artwork, so Chrome does not letterbox it.
  tmp="$HERE/.render-$base.html"
  {
    printf '<!doctype html><meta charset="utf-8"><style>'
    printf 'html,body{margin:0;padding:0;width:%spx;height:%spx;overflow:hidden}' "$w" "$h"
    printf 'img{display:block;width:%spx;height:%spx}' "$w" "$h"
    printf '</style><img src="%s.svg" alt="">' "$base"
  } > "$tmp"

  "$CHROME" --headless --disable-gpu --hide-scrollbars \
    --force-device-scale-factor="$SCALE" \
    --window-size="$w,$h" \
    --screenshot="$HERE/$base.png" \
    "file://$tmp" >/dev/null 2>&1

  rm -f "$tmp"

  if [ ! -f "$HERE/$base.png" ]; then
    echo "render-png: FAILED $base" >&2
    return 1
  fi
  printf '  %-24s %sx%s @%sx\n' "$base.png" "$((w * SCALE))" "$((h * SCALE))" "$SCALE"

  # Optional JPEG. The PNG stays the master: these are flat-colour diagrams, so
  # JPEG's chroma subsampling smears text edges that PNG keeps crisp. Only worth
  # it where a platform demands JPEG or the file size matters.
  if [ "$JPG" = "1" ]; then
    if command -v sips >/dev/null 2>&1; then
      # JPEG has no alpha; the SVGs already paint an opaque background, so a flatten
      # step is unnecessary here.
      sips -s format jpeg -s formatOptions "$QUALITY" \
        "$HERE/$base.png" --out "$HERE/$base.jpg" >/dev/null 2>&1
      if [ -f "$HERE/$base.jpg" ]; then
        printf '  %-24s q%s  %s KB\n' "$base.jpg" "$QUALITY" "$(( $(wc -c < "$HERE/$base.jpg") / 1024 ))"
      else
        echo "render-png: JPEG conversion failed for $base" >&2
        return 1
      fi
    else
      echo "render-png: JPG=1 needs sips (macOS). PNG written, JPEG skipped." >&2
    fi
  fi
}

FAILED=0
if [ $# -gt 0 ]; then
  for n in "$@"; do
    f="$HERE/${n%.svg}.svg"
    [ -f "$f" ] || { echo "render-png: no such asset: $f" >&2; FAILED=1; continue; }
    render "$f" || FAILED=1
  done
else
  shopt -s nullglob
  found=0
  for f in "$HERE"/*.svg; do
    found=1
    render "$f" || FAILED=1
  done
  [ "$found" -eq 1 ] || { echo "render-png: no .svg files in $HERE" >&2; exit 2; }
fi

exit "$FAILED"
