#!/usr/bin/env bash
# Regenerates every app icon and launch asset from the SVG masters in
# assets/branding/ (f1-icon-light.svg, f1-icon-dark.svg, f1-mark.svg).
#
# Generates (outputs are committed; rerun after changing a master):
#   iOS      AppIcon.appiconset (1024 any/dark/tinted, no alpha),
#            LaunchImage.imageset (120 pt rounded icon, 1x/2x/3x, light + dark)
#   Android  mipmap-*/ic_launcher.png (legacy), adaptive background/
#            foreground/monochrome layers (108 dp), drawable[-night]-*/launch_icon.png
#            (120 dp rounded icon, pre-12 launch), drawable[-night]-*/splash_icon.png
#            (288 dp canvas, API 31 system splash)
# Static XML/JSON (Contents.json, styles, colours, storyboard) is hand-written.
#
# Usage: scripts/build_assets.sh   (from the repo root)
set -euo pipefail

if [ ! -f assets/branding/f1-icon-light.svg ]; then
  echo "Run from the repo root." >&2
  exit 1
fi
if ! command -v rsvg-convert >/dev/null 2>&1; then
  echo "rsvg-convert missing. Install: apt-get install -y librsvg2-bin imagemagick" >&2
  exit 1
fi
if command -v magick >/dev/null 2>&1; then
  IM=(magick)
elif command -v convert >/dev/null 2>&1; then
  IM=(convert)
else
  echo "ImageMagick missing. Install: apt-get install -y librsvg2-bin imagemagick" >&2
  exit 1
fi

SRC=assets/branding
IOS=ios/Runner/Assets.xcassets
RES=android/app/src/main/res
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

LIGHT="$SRC/f1-icon-light.svg"
DARK="$SRC/f1-icon-dark.svg"
MARK_WHITE="$SRC/f1-mark.svg"

# Derived SVGs (temp only).
# Background-only gradient: the light icon without its mark paths.
grep -v '<path' "$LIGHT" > "$TMP/bg-light.svg"
sed 's/#FFFFFF/#FFF8F0/g' "$MARK_WHITE" > "$TMP/mark-cream.svg"
sed 's/#FFFFFF/#E39A74/g' "$MARK_WHITE" > "$TMP/mark-terracotta.svg"

# render <svg> <px> <out.png>
render() { rsvg-convert -w "$2" -h "$2" "$1" -o "$3"; }

# rounded <svg> <px> <out.png>: icon with 22.37% corner radius, transparent corners.
rounded() {
  local r
  r=$(awk -v s="$2" 'BEGIN{printf "%.4f", s*0.2237}')
  cat > "$TMP/mask.svg" <<SVG
<svg xmlns="http://www.w3.org/2000/svg" width="$2" height="$2"><rect width="$2" height="$2" rx="$r" ry="$r" fill="#fff"/></svg>
SVG
  render "$1" "$2" "$TMP/r-icon.png"
  rsvg-convert "$TMP/mask.svg" -o "$TMP/r-mask.png"
  "${IM[@]}" "$TMP/r-icon.png" -alpha set "$TMP/r-mask.png" -compose DstIn -composite "PNG32:$3"
}

# layer <mark.svg> <canvas px> <mark-artboard px> <out.png>: artboard centred on a transparent canvas.
layer() {
  rsvg-convert -w "$3" -h "$3" "$1" -o "$TMP/layer.png"
  "${IM[@]}" "$TMP/layer.png" -background none -gravity center -extent "$2x$2" "$4"
}

# ---- iOS app icon ----
ICONSET="$IOS/AppIcon.appiconset"
mkdir -p "$ICONSET"
rm -f "$ICONSET"/Icon-App-*.png
render "$LIGHT" 1024 "$TMP/i-light.png"
"${IM[@]}" "$TMP/i-light.png" -background white -alpha remove -alpha off "$ICONSET/AppIcon-1024.png"
render "$DARK" 1024 "$TMP/i-dark.png"
"${IM[@]}" "$TMP/i-dark.png" -background black -alpha remove -alpha off "$ICONSET/AppIcon-1024-dark.png"
render "$MARK_WHITE" 1024 "$TMP/i-mark.png"
"${IM[@]}" "$TMP/i-mark.png" -background black -alpha remove -alpha off -colorspace Gray "$ICONSET/AppIcon-1024-tinted.png"

# ---- iOS launch image (120 pt) ----
LI="$IOS/LaunchImage.imageset"
mkdir -p "$LI"
rounded "$LIGHT" 120 "$LI/LaunchImage.png"
rounded "$LIGHT" 240 "$LI/LaunchImage@2x.png"
rounded "$LIGHT" 360 "$LI/LaunchImage@3x.png"
rounded "$DARK" 120 "$LI/LaunchImage-dark.png"
rounded "$DARK" 240 "$LI/LaunchImage-dark@2x.png"
rounded "$DARK" 360 "$LI/LaunchImage-dark@3x.png"

# ---- Android ----
for d in mdpi:1 hdpi:1.5 xhdpi:2 xxhdpi:3 xxxhdpi:4; do
  name="${d%%:*}"
  f="${d##*:}"
  legacy=$(awk -v f="$f" 'BEGIN{print int(48*f)}')
  canvas=$(awk -v f="$f" 'BEGIN{print int(108*f)}')
  inner=$(awk -v f="$f" 'BEGIN{print int(72*f)}')
  launch=$(awk -v f="$f" 'BEGIN{print int(120*f)}')
  splash=$(awk -v f="$f" 'BEGIN{print int(288*f)}')
  splash_mark=$(awk -v f="$f" 'BEGIN{print int(160*f)}')

  mkdir -p "$RES/mipmap-$name" "$RES/drawable-$name" "$RES/drawable-night-$name"
  render "$LIGHT" "$legacy" "$RES/mipmap-$name/ic_launcher.png"
  render "$TMP/bg-light.svg" "$canvas" "$RES/mipmap-$name/ic_launcher_background.png"
  layer "$TMP/mark-cream.svg" "$canvas" "$inner" "$RES/mipmap-$name/ic_launcher_foreground.png"
  layer "$MARK_WHITE" "$canvas" "$inner" "$RES/mipmap-$name/ic_launcher_monochrome.png"

  rounded "$LIGHT" "$launch" "$RES/drawable-$name/launch_icon.png"
  rounded "$DARK" "$launch" "$RES/drawable-night-$name/launch_icon.png"
  layer "$TMP/mark-cream.svg" "$splash" "$splash_mark" "$RES/drawable-$name/splash_icon.png"
  layer "$TMP/mark-terracotta.svg" "$splash" "$splash_mark" "$RES/drawable-night-$name/splash_icon.png"
done

echo "Assets generated."
