#!/usr/bin/env bash
# Cutover checks for gafieira.brussels.
#
#   ./scripts/cutover-check.sh                         # live, production domain
#   ./scripts/cutover-check.sh https://x.onrender.com --preview
#   ./scripts/cutover-check.sh https://gafieira.brussels --live
#
# --preview  expects the preview host's built-in X-Robots-Tag: noindex.
# --live     expects the custom domain: no noindex, www 301, http -> https.
#
# Exit code 0 only when every check passes. No dependencies beyond bash, curl,
# openssl and the usual text tools.
set -uo pipefail

PROD="https://gafieira.brussels"
BASE="$PROD"
MODE="live"

for arg in "$@"; do
  case "$arg" in
    --preview) MODE="preview" ;;
    --live) MODE="live" ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    http://*|https://*) BASE="${arg%/}" ;;
    *) echo "unknown argument: $arg (try --help)" >&2; exit 2 ;;
  esac
done

HOST="${BASE#*://}"
HOST="${HOST%%/*}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0
pass() { PASS=$((PASS + 1)); printf '  ok    %s\n' "$1"; }
fail() { FAIL=$((FAIL + 1)); printf '  FAIL  %s\n' "$1"; }

hdr() { curl -sS --max-time 20 -D - -o /dev/null "$1" | tr -d '\r' | tr 'A-Z' 'a-z'; }
status() { curl -sS --max-time 25 -o /dev/null -w '%{http_code}' "$1"; }
redirect() { curl -sS --max-time 20 -o /dev/null -w '%{redirect_url}' "$1"; }
body() { curl -sS --max-time 30 "$1"; }

field() { awk -v k="$1" 'index($0, k ":") == 1 { sub(/^[^:]+:[[:space:]]*/, ""); print; exit }'; }

expect_status() {
  local url="$1" want="$2" label="$3" got
  got="$(status "$url")"
  if [ "$got" = "$want" ]; then pass "$label -> $got"; else fail "$label -> want $want, got $got"; fi
}

expect_redirect() {
  local url="$1" want="$2" label="$3" got
  got="$(redirect "$url")"
  if [ "$got" = "$want" ]; then pass "$label -> $got"; else fail "$label -> want $want, got ${got:-<none>}"; fi
}

expect_header() {
  local url="$1" name="$2" pattern="$3" label="${4:-$2 on $1}" value
  value="$(hdr "$url" | field "$name")"
  if printf '%s' "$value" | grep -qiE "$pattern"; then
    pass "$label ($name: $value)"
  else
    fail "$label (want $name matching /$pattern/, got '${value:-<absent>}')"
  fi
}

forbid_header() {
  local url="$1" name="$2" label="${3:-$2 on $1}" value
  value="$(hdr "$url" | field "$name")"
  if [ -z "$value" ]; then pass "$label ($name absent)"; else fail "$label (unexpected $name: $value)"; fi
}

canonical_of() {
  tr '\n' ' ' |
    grep -oiE '<link[^>]+rel="canonical"[^>]*>' |
    head -1 |
    grep -oiE 'href="[^"]+"' |
    cut -d'"' -f2
}

echo "Cutover checks — $BASE ($MODE)"
echo

# ---------------------------------------------------------------- home page
HOME_HTML="$TMP/home.html"
HOME_CODE="$(curl -sS --max-time 30 -o "$HOME_HTML" -w '%{http_code}' "$BASE/")"
[ "$HOME_CODE" = "200" ] && pass "home 200" || fail "home 200 (got $HOME_CODE)"

CANON="$(canonical_of < "$HOME_HTML")"
[ "$CANON" = "$PROD/" ] && pass "home canonical is $PROD/" || fail "home canonical is $PROD/ (got '${CANON:-<missing>}')"

for lang in fr-BE en x-default; do
  if grep -qiE "hreflang=\"$lang\"" "$HOME_HTML"; then
    pass "home hreflang $lang"
  else
    fail "home hreflang $lang (missing)"
  fi
done

# ---------------------------------------------------------------- html cache
expect_header "$BASE/" cache-control 'max-age=0'

# ---------------------------------------------------------------- security
expect_header "$BASE/" x-content-type-options 'nosniff'
expect_header "$BASE/" referrer-policy 'strict-origin'
expect_header "$BASE/" x-frame-options 'deny'
expect_header "$BASE/" permissions-policy 'camera=\(\)'
expect_header "$BASE/" strict-transport-security 'max-age=[0-9]+'

# ---------------------------------------------------------------- assets
CSS_OR_JS="$(grep -oE '/_next/static/[^"[:space:]]+\.(css|js)' "$HOME_HTML" | head -1)"
if [ -n "$CSS_OR_JS" ]; then
  expect_header "$BASE$CSS_OR_JS" cache-control 'immutable'
else
  fail "find a /_next/static asset in home HTML"
fi

IMAGE="$(grep -oE '/media/[^"[:space:]]+\.(avif|webp|jpg|jpeg|png)' "$HOME_HTML" | head -1)"
if [ -n "$IMAGE" ]; then
  expect_header "$BASE$IMAGE" cache-control 'max-age=604800'
else
  fail "find a /media image in home HTML"
fi

MP4="$(grep -oE '/media/[^"[:space:]]+\.mp4' "$HOME_HTML" | head -1)"
if [ -n "$MP4" ]; then
  RANGE_CODE="$(curl -sS --max-time 30 -o /dev/null -H 'Range: bytes=0-1023' -w '%{http_code}' "$BASE$MP4")"
  RANGE_HDR="$(curl -sS --max-time 30 -D - -o /dev/null -H 'Range: bytes=0-1023' "$BASE$MP4" | tr -d '\r' | tr 'A-Z' 'a-z' | field content-range)"
  if [ "$RANGE_CODE" = "206" ] && printf '%s' "$RANGE_HDR" | grep -q '^bytes 0-1023/'; then
    pass "mp4 range 206 ($RANGE_HDR)"
  else
    fail "mp4 range (status $RANGE_CODE, content-range '${RANGE_HDR:-<absent>}')"
  fi
else
  fail "find an .mp4 in home HTML"
fi

# ---------------------------------------------------------------- routes
expect_redirect "$BASE/fr" "$PROD/" "/fr 301 to /"
expect_redirect "$BASE/fr/" "$PROD/" "/fr/ 301 to /"

EN_CODE="$(status "$BASE/en")"
if [ "$EN_CODE" = "301" ]; then
  EN_LOC="$(redirect "$BASE/en")"
  if [ "$EN_LOC" = "$PROD/en/" ]; then pass "/en 301 to /en/"; else fail "/en 301 to /en/ (got $EN_LOC)"; fi
elif [ "$EN_CODE" = "200" ]; then
  EN_CANON="$(curl -sS --max-time 30 "$BASE/en" | canonical_of)"
  [ "$EN_CANON" = "$PROD/en/" ] && pass "bare /en serves 200 with /en/ canonical" \
    || fail "bare /en 200 but canonical is '$EN_CANON'"
else
  fail "bare /en -> 301 or 200 (got $EN_CODE)"
fi
expect_status "$BASE/en/" 200 "/en/ 200"
expect_header "$BASE/en/" cache-control 'max-age=0'

# ---------------------------------------------------------------- files
expect_status "$BASE/robots.txt" 200 "robots.txt 200"
ROBOTS="$(body "$BASE/robots.txt")"
printf '%s' "$ROBOTS" | grep -q "Sitemap: $PROD/sitemap.xml" \
  && pass "robots.txt has the sitemap line" \
  || fail "robots.txt sitemap line (want Sitemap: $PROD/sitemap.xml)"

expect_status "$BASE/sitemap.xml" 200 "sitemap.xml 200"
SITEMAP="$(body "$BASE/sitemap.xml")"
for url in "$PROD/" "$PROD/en/"; do
  printf '%s' "$SITEMAP" | grep -q "<loc>$url</loc>" \
    && pass "sitemap lists $url" \
    || fail "sitemap lists $url"
done
for lang in fr-BE en x-default; do
  printf '%s' "$SITEMAP" | grep -qiE "hreflang=\"$lang\"" \
    && pass "sitemap alternate $lang" \
    || fail "sitemap alternate $lang (missing)"
done

expect_status "$BASE/this-path-should-not-exist-$$" 404 "missing path returns 404"

FAVICON="$(grep -oE '<link[^>]+rel="icon"[^>]*>' "$HOME_HTML" | head -1 | grep -oE 'href="[^"]+"' | cut -d'"' -f2)"
if [ -n "$FAVICON" ]; then
  case "$FAVICON" in
    http*) expect_status "$FAVICON" 200 "favicon 200" ;;
    *) expect_status "$BASE$FAVICON" 200 "favicon 200" ;;
  esac
else
  fail "favicon link in home HTML"
fi

OG_IMAGE="$(grep -oE '<meta[^>]+og:image[^>]*>' "$HOME_HTML" | head -1 | grep -oE 'https://[^"]+' | head -1)"
if [ -n "$OG_IMAGE" ]; then
  case "$OG_IMAGE" in
    "$PROD"/*) expect_status "$OG_IMAGE" 200 "OG image 200 (absolute)" ;;
    *) fail "OG image must be absolute on $PROD (got $OG_IMAGE)" ;;
  esac
else
  fail "og:image meta tag in home HTML"
fi

if grep -q 'application/ld+json' "$HOME_HTML" && grep -q 'EducationalOrganization' "$HOME_HTML"; then
  pass "JSON-LD EducationalOrganization present"
else
  fail "JSON-LD EducationalOrganization present"
fi

# ---------------------------------------------------------------- tls
TLS="$(echo | openssl s_client -servername "$HOST" -connect "$HOST:443" -verify_hostname "$HOST" 2>/dev/null)"
if printf '%s' "$TLS" | grep -q 'Verify return code: 0 (ok)'; then
  pass "TLS chain and hostname valid ($HOST)"
else
  fail "TLS chain and hostname valid ($HOST)"
fi
CERT="$(printf '%s' "$TLS" | openssl x509 -noout -enddate 2>/dev/null)"
[ -n "$CERT" ] && pass "certificate readable ($CERT)" || fail "certificate readable"

# ---------------------------------------------------------------- host role
if [ "$MODE" = "preview" ]; then
  expect_header "$BASE/" x-robots-tag 'noindex'
else
  forbid_header "$BASE/" x-robots-tag "live host is indexable"
fi

if [ "$MODE" = "live" ] && [ "$BASE" = "$PROD" ]; then
  HTTP_CODE="$(status "http://$HOST/")"
  if [ "$HTTP_CODE" = "301" ]; then pass "http -> https 301"; else fail "http -> https 301 (got $HTTP_CODE)"; fi
  WWW_CODE="$(status "https://www.$HOST/")"
  WWW_LOC="$(redirect "https://www.$HOST/")"
  if [ "$WWW_CODE" = "301" ] && { [ "$WWW_LOC" = "$PROD/" ] || [ "$WWW_LOC" = "$PROD" ]; }; then
    pass "www 301 to apex ($WWW_LOC)"
  else
    fail "www 301 to apex (status $WWW_CODE, location '${WWW_LOC:-<none>}')"
  fi
fi

# ---------------------------------------------------------------- summary
echo
echo "$PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ] || exit 1
