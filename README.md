# Template for Nubo Plugin

## Build your plugin package

 1. Install [Node JS and NPM](https://nodejs.org/en/download/)
 2. Edit the package.json and change the name to a unique plugin name
 3. Add your code to the plugin
 4. Go to the plugin folder and install required modules: `npm install`
 5. Build the plugin: `npm run build`
 6. Check the admin console pages: `npm run check-admin -- <path to nubo-admin checkout>` (see below)
 7. Build a .tgz package for the plugin: `NUBO_ADMIN_DIR=<path to nubo-admin checkout> npm pack` (runs the check first)

## Admin console pages (API v2)

**Requires Nubo management with plugin API v2 (SysAid 13821 M5 or later).** Older management does not know API v2
folders: do not install a plugin with API v2 pages there. Since the console moved to Vue 3 (SysAid 13821 M6) the admin
console loads only API v2 folders; an old (API v1, Vue 2 `main.js`) folder is refused ("Needs migration").

The plugin's pages for the Nubo admin console live in the root `admin/` folder, which `src/main.ts` registers
(`staticFoldersPlugins: [{ path: "../admin", staticFolder: "admin" }]`, relative to `dist/main.js`). Management copies
the folder into the console (`src/plugins/<plugin id>/`) and rebuilds it when the plugin is activated; the Plugins
page shows the result ("Admin pages": ok, Build failed, Needs migration). The folder is not compiled by the plugin's
`tsc` (`tsconfig.json` `exclude`) and is shipped as is (`files` in `package.json`).

```
admin/
  nubo-admin-plugin.json   # { "apiVersion": 2 } — without it the folder is treated as an old (API v1) folder
  main.ts                  # export default defineAdminPlugin({ ... })
  pages/ExamplePage.vue    # a sample page: kit components + useApi()
```

**Descriptor** (`admin/main.ts`): `defineAdminPlugin({ id, routes, menu, locales, coreLocales, disabledMenu, extensions })`.

- `id` must be the plugin id (the package name): the console refuses a descriptor whose id differs from its folder.
  When you rename the package, rename the id too.
- `routes`: vue-router records with a unique `path` and `name` (a core route or another plugin's is refused) and
  `meta: { titleKey, permission?: ['/profiles', 'r'], siteAdmin?, chat? }`. The console gates the page by
  `permission` / `siteAdmin` and by the plugin being active; pages need no gate code.
- `menu`: items `{ key, titleKey, icon, to, group?, permission?, siteAdmin? }` (or a function of the session).
  `icon` is a [lucide](https://lucide.dev/icons/) component from `lucide-vue-next`; `group` is one of `overview`,
  `users`, `workspace`, `infrastructure`, `identity`, `security`, `plugins` (default). The `key` lets a site hide the
  item with `window.customDisabledMenuItems`.
- `locales`: the plugin's messages, under `plugins.<id>.*`; in pages `usePluginI18n().t('key')` (falls back to the
  console's messages). `coreLocales` renames console strings; `disabledMenu` hides console menu items (both commented
  out in the template).
- `extensions`: `'profile.fields'` adds fields to the core Profile page (`{ key, labelKey, type: 'text' | 'email' }`,
  saved with the profile).

**Imports**: only from `@/plugin-api` (kit components, `useApi`, `useSession`, `toast`, `useConfirm`,
`usePluginI18n`, ...), files inside `admin/`, and packages the console ships (`vue`, `vue-router`, `lucide-vue-next`,
`zod`, ...). Anything else under `@/` is private to the console; ESLint refuses it.

**Check before packing** (the same check management runs before it rebuilds the console; a failing plugin is
dropped as "Build failed"):

    npm run check-admin -- /path/to/nubo-admin   # or NUBO_ADMIN_DIR=/path/to/nubo-admin
    NUBO_ADMIN_DIR=/path/to/nubo-admin npm pack   # prepack runs the same check; it fails without the path

`/path/to/nubo-admin` is a nubo-admin checkout (the repository root) with `npm ci` done. The old names
`npm run check-admin-next` and `NUBO_ADMIN_NEXT_DIR` still work for one release (deprecated).

`scripts/check-admin.sh` copies `admin/` into `<nubo-admin>/src/plugins/<id>/` (`<id>` = the package name; it refuses if that folder exists: use a
scratch checkout or worktree with `node_modules`, never one management installs plugins into), runs
`npm run check:plugin -- <id>` (vue-tsc, ESLint: only `@/plugin-api`, nothing outside the folder; message syntax), ESLint
again with `vue/no-v-html` as an error and no warnings allowed, then the folder's own tests if it has any (`__tests__/`,
`*.test.ts`, `*.spec.ts`; vitest from the nubo-admin checkout's `node_modules`; `NO_TESTS=1` skips them), and removes the copy.
`--build` after the path adds a full console build. The tests are never packed (`files` in `package.json`) and the
console never builds or runs them. Every Nubo plugin repo has the same script; `nubo-plugin-template` is the reference
copy (only `ADMIN_DIR` differs).

Tests for the pages go in `admin/__tests__/` (`*.test.ts`, vitest + `@vue/test-utils` from the console; import the
page under test relatively).

The full contract (every export, loader rules, i18n order) is in the nubo-admin repository:
[`src/plugin-api/README.md`](https://github.com/nubosoftware/nubo-admin/blob/main/src/plugin-api/README.md).
