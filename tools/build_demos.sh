#!/usr/bin/env bash
# Rebuilds the live demos in demos/ from the app repositories.
#
#   APPS_DIR=~/apps FLUTTER_NEW=~/flutter FLUTTER_OLD=~/flutter-3.27.1 tools/build_demos.sh [id ...]
#
# APPS_DIR holds a clone of each app repository. Three apps are written for
# Flutter 3.27; the other four need 3.50 or newer. Each clone is copied to a
# temporary folder first, so the repositories themselves are never changed.
set -euo pipefail
cd "$(dirname "$0")/.."; ROOT=$PWD
: "${APPS_DIR:?}" "${FLUTTER_NEW:?}" "${FLUTTER_OLD:?}"

build() { # id, repo, sdk, screenshot, title, description
  local id=$1 repo=$2 sdk=$3 shot=$4 title=$5 desc=$6 tmp target=lib/main.dart
  tmp=$(mktemp -d)
  (cd "$APPS_DIR/$repo" && git archive HEAD) | tar x -C "$tmp"
  cp "$ROOT/tools/flutter_bootstrap.js" "$tmp/web/"
  sed -e "s|@TITLE@|$title|g" -e "s|@DESC@|$desc|g" -e "s|@REPO@|$repo|g" -e "s|@SHOT@|$shot|g" \
    "$ROOT/tools/app_index.html" > "$tmp/web/index.html"
  # Fixes that are not in the app repository yet.
  [ -f "$ROOT/tools/patches/$id.patch" ] && patch -s -d "$tmp" -p1 < "$ROOT/tools/patches/$id.patch"
  if [ "$id" = retail-banking ]; then
    cp "$ROOT/tools/main_demo_retail.dart" "$tmp/lib/main_demo.dart"; target=lib/main_demo.dart
  fi
  (cd "$tmp" && "$sdk/bin/flutter" build web --release --no-source-maps --base-href "/demos/$id/" -t "$target")
  local out=$tmp/build/web
  # CanvasKit is served from this site, one shared copy per Flutter version.
  local rev; rev=$(grep -o '"engineRevision":"[a-f0-9]*"' "$out/flutter_bootstrap.js" | cut -d'"' -f4)
  mkdir -p "$ROOT/demos/canvaskit/$rev/chromium"
  cp "$out"/canvaskit/canvaskit.{js,wasm} "$ROOT/demos/canvaskit/$rev/"
  cp "$out"/canvaskit/chromium/canvaskit.{js,wasm} "$ROOT/demos/canvaskit/$rev/chromium/"
  sed -i "s|@CANVASKIT@|/demos/canvaskit/$rev/|" "$out/flutter_bootstrap.js"
  # The rest is not used by the demos.
  rm -rf "$out"/{canvaskit,icons,manifest.json,favicon.png,flutter.js,flutter.js.map,flutter_service_worker.js,version.json}
  rm -rf "${ROOT:?}/demos/$id"; cp -r "$out" "$ROOT/demos/$id"; rm -rf "$tmp"
  echo "built demos/$id"
}

want() { [ $# -eq 1 ] || [[ " ${*:2} " == *" $1 "* ]]; }
want retail-banking "$@" && build retail-banking retail-banking-flutter "$FLUTTER_NEW" retail-1.webp "Retail Banking" "White-label banking app in English, Urdu and Arabic. Demo data, built with Flutter."
want neo-bank "$@" && build neo-bank neo-bank-dashboard "$FLUTTER_OLD" novabank-1.webp "Nova Bank" "Neo-bank dashboard with cards and spending insights. Demo data, built with Flutter."
want nova-wallet "$@" && build nova-wallet nova-wallet-flutter "$FLUTTER_OLD" novawallet-1.webp "Nova Wallet" "Digital wallet with QR payments. Demo data, built with Flutter."
want coinpulse "$@" && build coinpulse coinpulse "$FLUTTER_NEW" coinpulse-1.webp "CoinPulse" "Crypto tracker with charts and a portfolio. Demo data, built with Flutter."
want splitly "$@" && build splitly splitly-flutter "$FLUTTER_OLD" splitly-1.webp "Splitly" "Bill splitter with simplified settle-up. Demo data, built with Flutter."
want savvy-goals "$@" && build savvy-goals savvy-goals "$FLUTTER_NEW" savvy-1.webp "Savvy Goals" "Savings goals with milestones. Demo data, built with Flutter."
want expense-tracker "$@" && build expense-tracker flutter-expense-tracker "$FLUTTER_NEW" expense-1.webp "Expense Tracker" "Expenses, budgets and charts. Demo data, built with Flutter."
exit 0
