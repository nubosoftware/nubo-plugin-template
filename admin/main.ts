// Admin console pages of this plugin, plugin API v2 (the new admin console, nubo-admin `next/`).
// Contract and every export: nubo-admin/next/src/plugin-api/README.md. Import only from '@/plugin-api' (plus vue,
// vue-router, lucide-vue-next and the other packages the console ships) and from files inside this folder.
import { Puzzle } from 'lucide-vue-next'
import { defineAdminPlugin } from '@/plugin-api'

export default defineAdminPlugin({
  // Must equal the plugin id management gives this plugin (the package name in package.json): management copies this
  // folder to next/src/plugins/<id>/ and the console refuses a descriptor whose id differs from its folder.
  id: 'plugin-template',

  routes: [
    {
      // Path and name must not be used by a core page or another plugin (a clash is refused).
      path: '/PluginTemplate',
      name: 'PluginTemplate',
      component: () => import('./pages/ExamplePage.vue'),
      meta: {
        titleKey: 'title', // plugins.plugin-template.title (see locales)
        siteAdmin: true, // the page reads api/plugins/<id>, which needs '@/' rw; or permission: ['/profiles', 'r']
        // chat: { description: 'Plugin template example page' }, // the AI assistant may open it
      },
    },
  ],

  // Sidebar + command palette. `key` makes the item disableable (disabledMenu / window.customDisabledMenuItems).
  // group: overview | users | workspace | infrastructure | identity | security | plugins (default)
  menu: [{ key: 'PluginTemplate', titleKey: 'title', icon: Puzzle, to: '/PluginTemplate', siteAdmin: true }],

  // The plugin's own messages, under plugins.plugin-template.* (usePluginI18n().t('title')). A key the plugin does not
  // define falls back to the console's message (t('Name'), t('Refresh')) or the key itself.
  locales: {
    en: {
      title: 'Plugin template',
      subtitle: 'An example page: this plugin as management sees it',
      details: 'Plugin details',
      loadError: 'Could not load the plugin details',
      id: 'ID',
      version: 'Version',
      adminPages: 'Admin pages',
      active: 'Active',
      inactive: 'Inactive',
    },
    iw: {
      title: 'תבנית תוסף',
      subtitle: 'דף לדוגמה: התוסף הזה כפי שמערכת הניהול רואה אותו',
      details: 'פרטי התוסף',
      loadError: 'טעינת פרטי התוסף נכשלה',
      id: 'מזהה',
      version: 'גרסה',
      adminPages: 'דפי ניהול',
      active: 'פעיל',
      inactive: 'לא פעיל',
    },
  },

  // Renames of core strings (deep-merged over the console's messages).
  coreLocales: {
    // en: {
    //   Profiles: 'Profiles*',
    //   Platforms: 'Platforms*',
    // },
  },

  // Core menu items to hide (same keys as window.customDisabledMenuItems).
  disabledMenu: [
    // 'Organizations', 'Profiles', 'Groups', 'Apps', 'Telephony', 'Platforms', 'Plugins', 'Logs', 'Recordings',
    // 'Firewalls', 'EmailSetup', 'Entra', 'LDAP', 'Reports', 'Security', 'Admins', 'SessionMonitor', 'AIUsage',
  ],

  extensions: {
    // Extra fields on the core Profile page (saved with the profile; type 'email' is validated):
    // 'profile.fields': [{ key: 'orguser', labelKey: 'Organization User Name', type: 'text' }],
  },
})
