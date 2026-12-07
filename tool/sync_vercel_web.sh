#!/usr/bin/env bash
# Rebuild Flutter web and copy it where Vercel static hosting can find it.
set -euo pipefail
cd "$(dirname "$0")/.."
export PATH="/opt/homebrew/bin:$PATH"
flutter pub get
flutter build web --release --base-href /public/
rm -rf public
mkdir -p public
rsync -a --exclude '*.map' --exclude '.last_build_id' build/web/ public/
cp public/index.html index.html
echo "Updated public/ and ./index.html — commit and push to deploy."
