#!/usr/bin/env bash
# Pre-pack check of this plugin's admin console pages (plugin API v2, the ADMIN_DIR folder below): the same check
# management runs before it rebuilds the admin console, where a failing plugin is dropped as "Build failed".
#   1. copies ADMIN_DIR/ to <nubo-admin>/src/plugins/<id>/ of a nubo-admin checkout with node_modules (<id> = the
#      package name = the descriptor id in ADMIN_DIR/main.ts); refuses if that folder already exists;
#   2. npm run check:plugin -- <id>   (vue-tsc + ESLint: only @/plugin-api, nothing outside the folder; message syntax);
#   3. ESLint again with vue/no-v-html as an error and no warnings allowed;
#   4. the folder's own tests (__tests__/, *.test.ts, *.spec.ts), if it has any: vitest from the nubo-admin
#      checkout's node_modules (NUBO_PLUGIN_TESTS=<id>); NO_TESTS=1 skips them;
#   5. with --build, a full console build (npm run build in the nubo-admin checkout);
#   then removes the copy. Use a scratch checkout or worktree, never one whose management installs plugins.
#   usage: npm run check-admin -- <path to nubo-admin> [--build]     (or NUBO_ADMIN_DIR=<path>)
# `npm pack` runs it (prepack): NUBO_ADMIN_DIR=<path> npm pack
# Deprecated, kept for one release: the npm script name check-admin-next and the variable NUBO_ADMIN_NEXT_DIR
# (read when NUBO_ADMIN_DIR is not set).
# Same script in every Nubo plugin repo (nubo-plugin-template is the reference copy); only ADMIN_DIR differs.
set -euo pipefail
ADMIN_DIR=admin
ROOT=$(cd "$(dirname "$0")/.." && pwd)
ID=$(node -p 'require(process.argv[1]).name' "$ROOT/package.json")
NA=${1:-${NUBO_ADMIN_DIR:-${NUBO_ADMIN_NEXT_DIR:-}}}
BUILD=${2:-}
die() {
    echo "check-admin: $*" >&2
    exit 2
}
if [ -z "$NA" ]; then
    die "no nubo-admin checkout given. Run 'npm run check-admin -- <path to nubo-admin>' or set" \
        "NUBO_ADMIN_DIR (npm pack runs this check: NUBO_ADMIN_DIR=<path> npm pack)"
fi
if [ -z "${1:-}" ] && [ -z "${NUBO_ADMIN_DIR:-}" ]; then
    echo "check-admin: NUBO_ADMIN_NEXT_DIR is deprecated; set NUBO_ADMIN_DIR=<path to nubo-admin> instead" >&2
fi
[ -d "$NA" ] || die "$NA does not exist (NUBO_ADMIN_DIR or the argument must be a nubo-admin checkout)"
NA=$(cd "$NA" && pwd)
if [ ! -f "$NA/scripts/check-plugin.mjs" ] || [ ! -d "$NA/node_modules" ]; then
    die "$NA is not a nubo-admin checkout with node_modules and scripts/check-plugin.mjs (run npm ci in the" \
        "nubo-admin root; a checkout from before the console moved to the root (SysAid 13821 M6) has them in next/)"
fi
if ! grep -q NUBO_PLUGIN_TESTS "$NA/vite.config.ts"; then
    die "$NA predates plugin API v2 with plugin test isolation (SysAid 13821 M5); use a current nubo-admin checkout"
fi
[ -f "$ROOT/$ADMIN_DIR/main.ts" ] || die "$ADMIN_DIR/main.ts not found"
if ! grep -Eq "id: *['\"]$ID['\"]" "$ROOT/$ADMIN_DIR/main.ts"; then
    echo "check-admin: $ADMIN_DIR/main.ts must declare id: '$ID' (the package name); the console refuses another id" >&2
    exit 1
fi
DEST="$NA/src/plugins/$ID"
[ -e "$DEST" ] && die "$DEST already exists (installed by management?); use a scratch checkout or worktree"
mkdir -p "$NA/src/plugins"
trap 'rm -rf "$DEST"' EXIT
cp -a "$ROOT/$ADMIN_DIR" "$DEST"
cd "$NA"
npm run --silent check:plugin -- "$ID"
NUBO_LINT_PLUGINS=1 node_modules/.bin/eslint --no-warn-ignored --rule '{"vue/no-v-html":"error"}' --max-warnings 0 \
    "src/plugins/$ID"
TESTS=$(find "$DEST" -type f \( -path '*/__tests__/*' -o -name '*.test.*' -o -name '*.spec.*' \) -print -quit)
if [ -n "$TESTS" ] && [ -z "${NO_TESTS:-}" ]; then
    NUBO_PLUGIN_TESTS="$ID" node_modules/.bin/vitest run
fi
if [ "$BUILD" = "--build" ]; then
    npm run --silent build
fi
echo "check-admin: $ADMIN_DIR/ ($ID) passed check:plugin, no-v-html${TESTS:+ and its tests} in $NA"
