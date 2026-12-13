#!/usr/bin/env bash
# Checks the admin console pages (admin/, plugin API v2) against a nubo-admin checkout, the same check management
# runs before it rebuilds the console (a failing plugin is dropped with "Build failed"): copies admin/ to
# <next>/src/plugins/<id>/, runs `npm run check:plugin -- <id>` (vue-tsc + ESLint), optionally `npm run build`,
# then removes the copy. Run it before every `npm pack`.
#   usage: npm run check-admin -- <path to nubo-admin/next> [--build]
#          (or NUBO_ADMIN_NEXT=<path>; the checkout needs node_modules: `npm ci` in next/)
# <id> is the package name (= the plugin id management uses = the descriptor id in admin/main.ts).
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
NEXT=${1:-${NUBO_ADMIN_NEXT:-}}
BUILD=${2:-}
if [ -z "$NEXT" ] || [ ! -f "$NEXT/package.json" ] || [ ! -d "$NEXT/node_modules" ]; then
    echo "check-admin: give the path of a nubo-admin next/ checkout with node_modules (arg 1 or NUBO_ADMIN_NEXT)" >&2
    exit 2
fi
NEXT=$(cd "$NEXT" && pwd)
ID=$(node -p 'require(process.argv[1]).name' "$ROOT/package.json")
if ! grep -Eq "id: *['\"]$ID['\"]" "$ROOT/admin/main.ts"; then
    echo "check-admin: admin/main.ts must declare id: '$ID' (the package name); the console refuses another id" >&2
    exit 1
fi
DEST="$NEXT/src/plugins/$ID"
if [ -e "$DEST" ]; then
    echo "check-admin: $DEST already exists; remove it first (never check in a checkout management builds)" >&2
    exit 2
fi
trap 'rm -rf "$DEST"' EXIT
cp -a "$ROOT/admin" "$DEST"
cd "$NEXT"
npm run --silent check:plugin -- "$ID"
if [ "$BUILD" = "--build" ]; then
    npm run --silent build
fi
echo "check-admin: admin/ passed ($ID)"
