<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { RefreshCw } from 'lucide-vue-next'
import {
  Button,
  DescriptionList,
  EmptyState,
  PageHeader,
  SectionCard,
  StatusBadge,
  httpErrorMessage,
  useApi,
  usePluginI18n,
} from '@/plugin-api'

interface PluginInfo {
  id: string
  name?: string
  version?: string
  description?: string
  active?: boolean
  adminPages?: { status: string; message?: string }
}

const { t, pluginId } = usePluginI18n()
const api = useApi()
const plugin = ref<PluginInfo | null>(null)
const error = ref('')
const loading = ref(false)

// useApi() returns the response body and throws on HTTP errors; management replies { status: 1, ... } on success.
async function load() {
  loading.value = true
  error.value = ''
  try {
    const res = await api.get<{ status: number; message?: string; plugin?: PluginInfo }>(
      `api/plugins/${encodeURIComponent(pluginId)}`,
    )
    if (res.status !== 1 || !res.plugin) throw new Error(res.message || t('loadError'))
    plugin.value = res.plugin
  } catch (e) {
    plugin.value = null
    error.value = httpErrorMessage(e, t('loadError'))
  } finally {
    loading.value = false
  }
}
onMounted(load)

const items = computed(() =>
  plugin.value
    ? [
        { label: t('id'), value: plugin.value.id, mono: true },
        { label: t('Name'), value: plugin.value.name },
        { label: t('version'), value: plugin.value.version },
        { label: t('Description'), value: plugin.value.description },
        { label: t('adminPages'), value: plugin.value.adminPages?.status },
      ]
    : [],
)
</script>

<template>
  <div class="flex flex-col gap-4">
    <PageHeader
      :title="t('title')"
      :subtitle="t('subtitle')"
    >
      <template #actions>
        <Button
          variant="outline"
          :disabled="loading"
          data-test="plugin-template-refresh"
          @click="load"
        >
          <RefreshCw class="size-4" />{{ t('Refresh') }}
        </Button>
      </template>
    </PageHeader>
    <EmptyState
      v-if="error"
      :title="t('loadError')"
      :description="error"
      data-test="plugin-template-error"
    />
    <SectionCard
      v-else
      :title="t('details')"
      data-test="plugin-template-details"
    >
      <template #actions>
        <StatusBadge
          v-if="plugin"
          :tone="plugin.active ? 'ok' : 'neutral'"
          :label="plugin.active ? t('active') : t('inactive')"
        />
      </template>
      <DescriptionList :items="items" />
    </SectionCard>
  </div>
</template>
