#!/usr/bin/env bash
# Verify a release APK before distributing it. Read-only.
#
#   bash release_tools/verify_release_apk.sh APK --package PACKAGE --cert-sha256 FINGERPRINT
#
# FINGERPRINT is the SHA-256 of YOUR upload/release certificate, as printed by
#   keytool -list -v -keystore /path/outside/project/wastealth-upload.jks -alias upload
# (colons optional, any case). Fails if the APK is signed with the Android
# debug key, by another certificate, has another package name, is debuggable,
# allows backup, or was built without the public Supabase settings.
set -euo pipefail
apk="${1:-}"; shift || true
pkg=""; cert=""
while [ $# -gt 0 ]; do
  case "$1" in
    --package) pkg="${2:-}"; shift 2 ;;
    --cert-sha256) cert="${2:-}"; shift 2 ;;
    *) echo "Unknown argument: $1" >&2; exit 2 ;;
  esac
done
[ -f "$apk" ] && [ -n "$pkg" ] && [ -n "$cert" ] || { echo "Usage: $0 APK --package PACKAGE --cert-sha256 FINGERPRINT" >&2; exit 2; }
want="$(printf '%s' "$cert" | tr -d ':[:space:]' | tr 'A-F' 'a-f')"
[[ "$want" =~ ^[0-9a-f]{64}$ ]] || { echo "--cert-sha256 must be a SHA-256 fingerprint (64 hex digits)" >&2; exit 2; }

sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"
bt="$(ls -d "$sdk"/build-tools/* 2>/dev/null | sort -V | tail -1 || true)"
apksigner="${APKSIGNER:-$bt/apksigner}"; aapt2="${AAPT2:-$bt/aapt2}"
[ -x "$apksigner" ] && [ -x "$aapt2" ] || { echo "Set ANDROID_HOME (needs build-tools with apksigner and aapt2)" >&2; exit 2; }

fail=0
certs="$("$apksigner" verify --print-certs "$apk" 2>&1)" || { echo "FAIL: signature does not verify"; exit 1; }
if grep -q "CN=Android Debug" <<<"$certs"; then echo "FAIL: signed with the Android DEBUG key; never distribute this APK"; fail=1; fi
signers="$(grep -c '^Signer #[0-9]* certificate SHA-256 digest' <<<"$certs" || true)"
got="$(grep -m1 '^Signer #1 certificate SHA-256 digest' <<<"$certs" | awk '{print $NF}' | tr 'A-F' 'a-f')"
if [ "$signers" != "1" ]; then echo "FAIL: expected exactly one signer, found $signers"; fail=1; fi
if [ "$got" != "$want" ]; then echo "FAIL: signer SHA-256 $got does not match the expected certificate"; fail=1; else echo "OK: signed with the expected certificate"; fi

badging="$("$aapt2" dump badging "$apk")"
name="$(sed -n "s/^package: name='\([^']*\)'.*/\1/p" <<<"$badging")"
if [ "$name" != "$pkg" ]; then echo "FAIL: package is $name, expected $pkg"; fail=1; else echo "OK: package $name"; fi
case "$name" in com.example.*) echo "WARN: com.example.* is rejected by Google Play (sideload only)";; esac
if grep -q "application-debuggable" <<<"$badging"; then echo "FAIL: APK is debuggable"; fail=1; else echo "OK: not debuggable"; fi
manifest="$("$aapt2" dump xmltree --file AndroidManifest.xml "$apk")"
if grep -q "allowBackup(0x01010280)=false" <<<"$manifest"; then echo "OK: allowBackup=false"; else echo "FAIL: allowBackup is not false"; fail=1; fi
version="$(sed -n "s/.*versionCode='\([0-9]*\)' versionName='\([^']*\)'.*/\2 (\1)/p" <<<"$badging")"
echo "INFO: version $version"
# Public Supabase settings are compiled in from wastealth.public.json
# (--dart-define-from-file). Without them, student verification and photo
# uploads are switched off in the app.
supa="$(for so in $(unzip -Z1 "$apk" 'lib/*/libapp.so' 2>/dev/null); do unzip -p "$apk" "$so"; done | grep -aoE 'https://[a-z0-9]{20}\.supabase\.co' | sort -u || true)"
if [ -z "$supa" ]; then echo "FAIL: no Supabase project URL compiled in; build with --dart-define-from-file=wastealth.public.json"; fail=1
elif [ "$(wc -l <<<"$supa")" != 1 ]; then echo "FAIL: more than one Supabase project URL compiled in"; fail=1
else echo "OK: Supabase project ${supa#https://} compiled in"; fi
[ "$fail" = 0 ] && echo "PASS: $apk" || { echo "BLOCKED: do not distribute $apk"; exit 1; }
