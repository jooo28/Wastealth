#!/usr/bin/env bash
# Vercel build step for the Flutter Web frontend. Only PUBLIC client
# configuration is compiled into the web bundle. Never set a Supabase
# service_role/secret key, a Firebase service account or any private
# credential as a Vercel environment variable used here.
set -euo pipefail
SDK_DIR="${FLUTTER_SDK_DIR:-$PWD/.flutter-sdk}"
export PATH="$SDK_DIR/flutter/bin:$PATH"

: "${FIREBASE_WEB_API_KEY:?Set FIREBASE_WEB_API_KEY (Firebase console > Project settings > Web app)}"
: "${FIREBASE_WEB_APP_ID:?Set FIREBASE_WEB_APP_ID (format 1:<sender>:web:<hex>)}"

# Refuse anything that looks like a private Supabase key.
check_public_supabase_key() {
  local key="$1"
  [ -z "$key" ] && return 0
  case "$key" in
    sb_publishable_*) return 0 ;;
    sb_secret_*) echo "Refusing sb_secret_ key in a frontend build" >&2; exit 1 ;;
  esac
  local payload
  payload="$(printf '%s' "$key" | cut -d. -f2 | tr '_-' '/+')"
  while [ $(( ${#payload} % 4 )) -ne 0 ]; do payload="${payload}="; done
  if ! printf '%s' "$payload" | base64 -d 2>/dev/null | grep -q '"role" *: *"anon"'; then
    echo "SUPABASE_PUBLISHABLE_KEY must be a publishable or anon key (service_role refused)" >&2
    exit 1
  fi
}
check_public_supabase_key "${SUPABASE_PUBLISHABLE_KEY:-}"

# Production web builds must carry the public Supabase settings: item photos
# and student ID uploads both go through Supabase Edge Functions.
if [ "${VERCEL_ENV:-}" = "production" ]; then
  : "${SUPABASE_URL:?Production build requires SUPABASE_URL}"
  : "${SUPABASE_PUBLISHABLE_KEY:?Production build requires SUPABASE_PUBLISHABLE_KEY}"
fi

defines=(
  "--dart-define=FIREBASE_WEB_API_KEY=${FIREBASE_WEB_API_KEY}"
  "--dart-define=FIREBASE_WEB_APP_ID=${FIREBASE_WEB_APP_ID}"
)
for name in FIREBASE_PROJECT_ID FIREBASE_MESSAGING_SENDER_ID FIREBASE_AUTH_DOMAIN \
            FIREBASE_STORAGE_BUCKET FIREBASE_MEASUREMENT_ID SUPABASE_URL SUPABASE_PUBLISHABLE_KEY \
            WASTEALTH_CHAT_QUOTA WASTEALTH_INTERACTION_QUOTA \
            WASTEALTH_ORDER_QUOTA WASTEALTH_PUBLICATION_QUOTA WASTEALTH_REMOTE_UI_FLAGS \
            WASTEALTH_DELETION_REQUESTS; do
  if [ -n "${!name:-}" ]; then defines+=("--dart-define=${name}=${!name}"); fi
done

flutter build web --release --no-pub --no-web-resources-cdn "${defines[@]}"
test -f build/web/index.html
test -f build/web/canvaskit/canvaskit.wasm
echo "Flutter web build ready in build/web"
