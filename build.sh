#!/usr/bin/env bash
# Build script for Render static site.
# Stages ONLY the site files into dist/ — the AI markdown docs (DESIGN-brief,
# MEDIA-spec, COPY, brand-spec) stay at the repo root and are never published.
set -euo pipefail
cd "$(dirname "$0")"

rm -rf dist
mkdir -p dist

cp index.html dist/index.html
cp -R medias dist/medias

echo "dist/ contents:"
find dist -type f | sort
