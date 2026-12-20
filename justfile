# trapez.chat — static site (Hugo)

# Show the available recipes
default:
    @just --list

# Live preview on http://localhost:1313 (with the current eRecht24 texts)
serve: legal-optional
    hugo server --bind 127.0.0.1 --port 1313 --navigateToChanged

# Production build into public/
build: legal-optional
    hugo --minify --gc --baseURL "https://trapez.chat/"

# Fetch imprint and privacy from eRecht24 into data/erecht24/ — fails loudly
legal:
    ./scripts/fetch-erecht24.sh

# The same, but a failure only warns: a preview is worth having while offline
[private]
legal-optional:
    @./scripts/fetch-erecht24.sh --optional

# Build and report anything still carrying a placeholder
check: build
    @echo "--- placeholders still in the build ---"
    @! grep -rlE 'TRAPEZ_[A-Z_]+' public/ || true
    @echo "--- third-party requests in the build (expect none) ---"
    @! grep -rhoE 'https?://[a-z0-9.-]+' public/ --include='*.html' --include='*.css' \
        | grep -vE 'trapez\.chat|github\.com|ec\.europa\.eu|www\.w3\.org|gmpg\.org|www\.hetzner\.com' \
        | sort -u || true

# Remove build output and the fetched legal texts
clean:
    rm -rf public resources/_gen data/erecht24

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

# Rebuild static/og.png from og/og.html (needs google-chrome)
og:
    #!/usr/bin/env bash
    set -euo pipefail
    python3 -m http.server 8794 --bind 127.0.0.1 >/dev/null 2>&1 &
    srv=$!
    trap 'kill $srv 2>/dev/null || true' EXIT
    sleep 1.5
    google-chrome --headless --disable-gpu --hide-scrollbars \
      --force-device-scale-factor=1 --virtual-time-budget=3000 \
      --window-size=1200,630 --screenshot=static/og.png \
      http://127.0.0.1:8794/og/og.html >/dev/null 2>&1
    ls -l static/og.png
