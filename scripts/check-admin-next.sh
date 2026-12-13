#!/usr/bin/env bash
# Pre-pack check of this plugin's admin console pages (plugin API v2, the V2_DIR folder below): the same check
# management runs before it rebuilds the new console, where a failing plugin is dropped as "Build failed".
#   1. copies V2_DIR/ to <next>/src/plugins/<id>/ of a nubo-admin next/ checkout with node_modules (<id> = the package
#      name = the descriptor id in V2_DIR/main.ts); refuses if that folder already exists;
#   2. npm run check:plugin -- <id>   (vue-tsc + ESLint: only @/plugin-api, nothing outside the folder; message syntax);
#   3. ESLint again with vue/no-v-html as an error and no warnings allowed;
#   4. the folder's own tests (__tests__/, *.test.ts, *.spec.ts), if it has any: vitest from next/'s node_modules
#      (NUBO_PLUGIN_TESTS=<id>); NO_TESTS=1 skips them;
#   5. with --build, a full console build (npm run build in next/);
#   then removes the copy. Use a scratch checkout or worktree, never one whose management installs plugins.
#   usage: npm run check-admin-next -- <path to nubo-admin/next> [--build]     (or NUBO_ADMIN_NEXT_DIR=<path>)
# `npm pack` runs it (prepack): NUBO_ADMIN_NEXT_DIR=<path> npm pack
# Same script in every Nubo plugin repo (nubo-plugin-template is the reference copy); only V2_DIR differs.
set -euo pipefail
V2_DIR=admin
ROOT=$(cd "$(dirname "$0")/.." && pwd)
ID=$(node -p 'require(process.argv[1]).name' "$ROOT/package.json")
NEXT=${1:-${NUBO_ADMIN_NEXT_DIR:-}}
BUILD=${2:-}
die() {
    echo "check-admin-next: $*" >&2
    exit 2
}
if [ -z "$NEXT" ]; then
    die "no nubo-admin next/ checkout given. Run 'npm run check-admin-next -- <path to nubo-admin/next>' or set" \
        "NUBO_ADMIN_NEXT_DIR (npm pack runs this check: NUBO_ADMIN_NEXT_DIR=<path> npm pack)"
fi
[ -d "$NEXT" ] || die "$NEXT does not exist (NUBO_ADMIN_NEXT_DIR or the argument must be a nubo-admin next/ checkout)"
NEXT=$(cd "$NEXT" && pwd)
if [ ! -f "$NEXT/scripts/check-plugin.mjs" ] || [ ! -d "$NEXT/node_modules" ]; then
    die "$NEXT is not a nubo-admin next/ checkout with node_modules and scripts/check-plugin.mjs (npm ci in next/)"
fi
if ! grep -q NUBO_PLUGIN_TESTS "$NEXT/vite.config.ts"; then
    die "$NEXT predates plugin API v2 with plugin test isolation (SysAid 13821 M5); use a current nubo-admin checkout"
fi
[ -f "$ROOT/$V2_DIR/main.ts" ] || die "$V2_DIR/main.ts not found"
if ! grep -Eq "id: *['\"]$ID['\"]" "$ROOT/$V2_DIR/main.ts"; then
    echo "check-admin-next: $V2_DIR/main.ts must declare id: '$ID' (the package name); the console refuses another id" >&2
    exit 1
fi
DEST="$NEXT/src/plugins/$ID"
[ -e "$DEST" ] && die "$DEST already exists (installed by management?); use a scratch checkout or worktree"
mkdir -p "$NEXT/src/plugins"
trap 'rm -rf "$DEST"' EXIT
cp -a "$ROOT/$V2_DIR" "$DEST"
cd "$NEXT"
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
echo "check-admin-next: $V2_DIR/ ($ID) passed check:plugin, no-v-html${TESTS:+ and its tests} in $NEXT"
