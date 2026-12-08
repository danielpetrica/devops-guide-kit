#!/usr/bin/env bash
#
# External smoke test for one app. Proves the deployment from the outside
# instead of trusting CI.
#
#   APP_URL=https://app.example.com \
#   ORIGIN_IP=203.0.113.10 \
#   APP_HOST=app.example.com \
#   ./smoke-test.sh
#
# Exit 0 means every check passed. ORIGIN_IP is the origin's public address.
set -uo pipefail

APP_URL="${APP_URL:?set APP_URL}"
ORIGIN_IP="${ORIGIN_IP:?set ORIGIN_IP}"
APP_HOST="${APP_HOST:-$(printf '%s' "$APP_URL" | sed -e 's|https\?://||' -e 's|/.*||')}"
HEALTH_PATH="${HEALTH_PATH:-/up}"

fail=0
pass() { printf 'PASS  %-36s %s\n' "$1" "$2"; }
bad()  { printf 'FAIL  %-36s %s\n' "$1" "$2"; fail=1; }

code_of() { curl -s -o /dev/null -m 15 -w '%{http_code}' "$1" 2>/dev/null || echo 000; }

# 1. Public URL through Cloudflare answers 2xx.
code="$(code_of "$APP_URL/")"
case "$code" in 2??) pass "public url" "$code" ;; *) bad "public url" "expected 2xx, got $code" ;; esac

# 2. Health endpoint answers 2xx.
code="$(code_of "$APP_URL$HEALTH_PATH")"
case "$code" in 2??) pass "health endpoint" "$code" ;; *) bad "health endpoint" "expected 2xx, got $code" ;; esac

# 3. The origin must not answer directly. Timeout, refusal or reset is good;
#    these are the pass conditions for a closed origin.
direct="$(curl -s -o /dev/null -m 6 -w '%{http_code}' --resolve "${APP_HOST}:443:${ORIGIN_IP}" "https://${APP_HOST}/" 2>/dev/null || echo 000)"
case "$direct" in
  000) pass "origin direct blocked" "no answer" ;;
  *)   bad  "origin direct blocked" "origin answered $direct" ;;
esac

# 4. Origin TLS must not be Traefik's default certificate.
if command -v openssl >/dev/null 2>&1; then
  issuer="$(timeout 8 openssl s_client -connect "${ORIGIN_IP}:443" -servername "$APP_HOST" </dev/null 2>/dev/null \
    | openssl x509 -noout -issuer 2>/dev/null || true)"
  case "$issuer" in
    *"TRAEFIK DEFAULT CERT"*) bad "origin certificate" "TRAEFIK DEFAULT CERT" ;;
    "")                       printf 'SKIP  %-36s %s\n' "origin certificate" "origin not reachable from here (expected behind the firewall)" ;;
    *)                        pass "origin certificate" "$issuer" ;;
  esac
fi

# 5. No Traefik metrics leaking through the app host.
code="$(code_of "$APP_URL/metrics")"
if [ "$code" = "200" ]; then
  bad "/metrics exposure" "200 (must not be 200)"
else
  pass "/metrics exposure" "$code"
fi

exit "$fail"
