#!/usr/bin/env bash
# jareeda production deploy — runs ON the h6 server, needs nothing from any laptop.
#
#   ./deploy.sh            deploy only if GitHub has new commits on $DEPLOY_BRANCH
#   ./deploy.sh --force    rebuild and redeploy the current commit anyway
#
# Steps: .env check -> git fetch/reset -> composer -> npm build -> migrate ->
#        cache rebuild -> health check (/up) -> roll back to the previous commit on failure.
#
# Made with Love ❤️ in Bahrain 🇧🇭 · Architect By Doy
set -Eeuo pipefail

APP_DIR="${APP_DIR:-/home/jareeda.doy.tech/app}"
DEPLOY_BRANCH="${DEPLOY_BRANCH:-chore/laravel-13.48}"
PHP_BIN="${PHP_BIN:-/usr/local/lsws/lsphp86/bin/php}"
COMPOSER_BIN="${COMPOSER_BIN:-$(command -v composer || echo /usr/local/bin/composer)}"
HEALTH_URL="${HEALTH_URL:-https://jareeda.doy.tech/up}"
LOCK_FILE="${LOCK_FILE:-/tmp/jareeda-deploy.lock}"
FORCE=0; [[ "${1:-}" == "--force" ]] && FORCE=1

log() { printf '[%s] %s\n' "$(date -u +%FT%TZ)" "$*"; }

exec 9>"$LOCK_FILE"
flock -n 9 || { log "another deploy is running, skipping"; exit 0; }

cd "$APP_DIR"

# 1. Environment checks
[[ -f .env ]] || { log "FATAL: $APP_DIR/.env is missing"; exit 1; }
grep -q '^APP_KEY=base64:' .env || { log "FATAL: APP_KEY is not set in .env"; exit 1; }
for key in APP_URL DB_CONNECTION; do
  grep -q "^${key}=" .env || { log "FATAL: $key missing in .env"; exit 1; }
done

# 2. Anything new?
git fetch --quiet origin "$DEPLOY_BRANCH"
PREV="$(git rev-parse HEAD)"
NEXT="$(git rev-parse "origin/$DEPLOY_BRANCH")"
FAILED_FILE="$APP_DIR/storage/framework/deploy-failed-sha"
if [[ "$PREV" == "$NEXT" && $FORCE -eq 0 ]]; then
  exit 0
fi
# Don't retry a commit that already failed and was rolled back, until --force.
if [[ $FORCE -eq 0 && -f "$FAILED_FILE" && "$(cat "$FAILED_FILE")" == "$NEXT" ]]; then
  exit 0
fi
log "deploying $DEPLOY_BRANCH ${PREV:0:7} -> ${NEXT:0:7}"

build() {
  "$PHP_BIN" "$COMPOSER_BIN" install --no-dev --optimize-autoloader --no-interaction --no-progress --quiet
  if command -v npm >/dev/null 2>&1; then
    npm ci --no-audit --no-fund --loglevel=error
    npm run build --silent
  else
    log "WARN: npm not found, keeping existing public/build"
  fi
  "$PHP_BIN" artisan migrate --force --no-interaction
  "$PHP_BIN" artisan storage:link --quiet 2>/dev/null || true
  "$PHP_BIN" artisan optimize:clear --quiet
  "$PHP_BIN" artisan config:cache --quiet
  "$PHP_BIN" artisan route:cache --quiet
  "$PHP_BIN" artisan view:cache --quiet
}

healthy() {
  local code
  for _ in 1 2 3 4 5; do
    code="$(curl -s -o /dev/null -w '%{http_code}' --max-time 20 "$HEALTH_URL" || true)"
    [[ "$code" == "200" ]] && return 0
    sleep 3
  done
  log "health check failed: $HEALTH_URL returned $code"
  return 1
}

# 3. Update code and build
git reset --quiet --hard "$NEXT"
if build && healthy; then
  log "deploy ok at ${NEXT:0:7}"
  rm -f "$FAILED_FILE"
  exit 0
fi

# 4. Roll back
log "ROLLBACK to ${PREV:0:7}"
echo "$NEXT" > "$FAILED_FILE"
git reset --quiet --hard "$PREV"
build || true
healthy && log "rolled back, site healthy at ${PREV:0:7}" || log "ROLLBACK ALSO UNHEALTHY — check manually"
exit 1
