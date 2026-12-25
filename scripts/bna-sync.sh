#!/usr/bin/env bash
# Fetch Bahrain News Agency (BNA) RSS feeds and import them into jareeda.
# Runs ON the h6 server from cron every 30 minutes. Re-running is safe:
# news:import-bna skips any article whose link is already stored.
#
# BNA_BASE can point at a relay (for example a Cloudflare Worker) if bna.bh
# refuses this server's IP; the relay must keep the same paths.
set -Eeuo pipefail

APP_DIR="${APP_DIR:-/home/jareeda.doy.tech/app}"
PHP_BIN="${PHP_BIN:-/usr/local/lsws/lsphp86/bin/php}"
BNA_BASE="${BNA_BASE:-https://www.bna.bh}"
UA='Mozilla/5.0 (Macintosh; Intel Mac OS X 14_0) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36'
LOCK_FILE="${LOCK_FILE:-/tmp/jareeda-bna-sync.lock}"

exec 9>"$LOCK_FILE"
flock -n 9 || { echo "sync already running"; exit 0; }

TMP="$(mktemp -d)"; trap 'rm -rf "$TMP"' EXIT

# name|locale|path
FEEDS=(
  "ar-pm|ar|/GenerateRssFeed.aspx?type=prime-minister&page=1"
  "en-153|en|/en/GenerateRssFeed.aspx?categoryId=153"
  "en-155|en|/en/GenerateRssFeed.aspx?categoryId=155"
  "en-176|en|/en/GenerateRssFeed.aspx?categoryId=176"
  "en-177|en|/en/GenerateRssFeed.aspx?categoryId=177"
  "en-179|en|/en/GenerateRssFeed.aspx?categoryId=179"
  "en-180|en|/en/GenerateRssFeed.aspx?categoryId=180"
  "en-181|en|/en/GenerateRssFeed.aspx?categoryId=181"
)

fail=0
for entry in "${FEEDS[@]}"; do
  IFS='|' read -r name locale path <<< "$entry"
  file="$TMP/$name.xml"
  if ! curl -s -L -A "$UA" --max-time 60 -o "$file" "${BNA_BASE}${path}" || ! grep -q '<item' "$file"; then
    echo "$(date -u +%FT%TZ) $name: download failed or empty"; fail=$((fail+1)); continue
  fi
  printf '%s %s: ' "$(date -u +%FT%TZ)" "$name"
  (cd "$APP_DIR" && "$PHP_BIN" artisan news:import-bna "$file" --locale="$locale")
done

[[ $fail -lt ${#FEEDS[@]} ]] || { echo "all feeds failed"; exit 1; }
