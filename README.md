# Template for Nubo Plugin

## Build your plugin package

 1. Install [Node JS and NPM](https://nodejs.org/en/download/)
 2. Edit the package.json and change the name to a unique plugin name
 3. Add your code to the plugin
 4. Go to the plugin folder and install required modules: `npm install`
 5. Build the plugin: `npm run build`
 6. Check the admin console pages: `npm run check-admin -- <path to nubo-admin/next>` (see below)
 7. Build a .tgz package for the plugin: `npm pack`

## Admin console pages (API v2)

The plugin's pages for the Nubo admin console live in the root `admin/` folder, which `src/main.ts` registers
(`staticFoldersPlugins: [{ path: "../admin", staticFolder: "admin" }]`, relative to `dist/main.js`). Management copies
the folder into the console (`next/src/plugins/<plugin id>/`) and rebuilds it when the plugin is activated; the Plugins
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

**Checks**: management runs the same check before every build and drops a plugin that fails it. Before `npm pack`:

```sh
npm run check-admin -- /path/to/nubo-admin/next           # vue-tsc + ESLint on admin/ (npm run check:plugin)
npm run check-admin -- /path/to/nubo-admin/next --build   # ... and a full console build
```

It copies `admin/` to `next/src/plugins/<id>/` of that checkout (which needs `npm ci`), runs the check and removes the
copy. Use a scratch checkout, not one management builds from.

The full contract (every export, loader rules, i18n order) is in the nubo-admin repository:
[`next/src/plugin-api/README.md`](https://github.com/nubosoftware/nubo-admin/blob/main/next/src/plugin-api/README.md).
