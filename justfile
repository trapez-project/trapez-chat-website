# trapez.chat — static site (Hugo)

# Show the available recipes
default:
    @just --list

# Live preview on http://localhost:1313
serve:
    hugo server --bind 127.0.0.1 --port 1313 --navigateToChanged

# Production build into public/
build:
    hugo --minify --gc --baseURL "https://trapez.chat/"

# Build and report anything still carrying a placeholder
check: build
    @echo "--- placeholders still in the build ---"
    @! grep -rlE 'TRAPEZ_[A-Z_]+' public/ || true
    @echo "--- third-party requests in the build (expect none) ---"
    @! grep -rhoE 'https?://[a-z0-9.-]+' public/ --include='*.html' --include='*.css' \
        | grep -vE 'trapez\.chat|github\.com|ec\.europa\.eu|www\.w3\.org|gmpg\.org' \
        | sort -u || true

# Remove build output
clean:
    rm -rf public resources/_gen

# Rebuild the self-hosted Archivo subsets (needs python3-fonttools and brotli)
fonts:
    #!/usr/bin/env bash
    set -euo pipefail
    tmp="$(mktemp -d)"
    trap 'rm -rf "$tmp"' EXIT
    curl -sL -o "$tmp/Archivo.ttf" \
      'https://raw.githubusercontent.com/google/fonts/main/ofl/archivo/Archivo%5Bwdth%2Cwght%5D.ttf'
    curl -sL -o static/fonts/Archivo-OFL.txt \
      'https://raw.githubusercontent.com/google/fonts/main/ofl/archivo/OFL.txt'
    python3 -m fontTools.varLib.instancer "$tmp/Archivo.ttf" wght=400:700 wdth=80:125 -o "$tmp/lim.ttf"
    lat='U+0000-00FF,U+0131,U+0152-0153,U+2000-206F,U+20AC,U+2122,U+2212,U+FEFF,U+FFFD'
    ext='U+0100-012F,U+0132-0151,U+0154-024F,U+0259,U+1E00-1E9F,U+1EF2-1EFF,U+2020,U+20A0-20AB,U+20AD-20C0,U+2113,U+2C60-2C7F,U+A720-A7FF'
    python3 -m fontTools.subset "$tmp/lim.ttf" --unicodes="$lat" --flavor=woff2 --output-file=static/fonts/archivo-latin.woff2
    python3 -m fontTools.subset "$tmp/lim.ttf" --unicodes="$ext" --flavor=woff2 --output-file=static/fonts/archivo-latin-ext.woff2
    ls -l static/fonts/
