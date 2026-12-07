#!/usr/bin/env bash
# Install Flutter on the Vercel Linux builder and emit build/web.
set -euo pipefail
cd "$(dirname "$0")"

FLUTTER_DIR="${HOME}/flutter-sdk"
if [[ ! -x "${FLUTTER_DIR}/bin/flutter" ]]; then
  git clone https://github.com/flutter/flutter.git --depth 1 --branch stable "${FLUTTER_DIR}"
fi
export PATH="${FLUTTER_DIR}/bin:${PATH}"
flutter config --no-analytics --enable-web
flutter pub get
flutter build web --release --base-href /
