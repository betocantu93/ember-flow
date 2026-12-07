<script setup lang="ts">
import EmberMount from './EmberMount.vue';

defineProps<{
  /** File name in docs/demos without extension, e.g. "basic" for docs/demos/basic.gts. */
  name: string;
  /** Height of the demo canvas. A flow fills its container, so the container needs one. */
  height?: string;
}>();
</script>

<template>
  <div class="ember-demo" :style="{ height: height ?? '320px' }">
    <ClientOnly>
      <EmberMount :name="name" />
      <template #fallback>
        <div class="ember-demo__placeholder">Loading demo…</div>
      </template>
    </ClientOnly>
  </div>
</template>
