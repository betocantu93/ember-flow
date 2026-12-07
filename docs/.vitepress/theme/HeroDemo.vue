<script setup lang="ts">
import EmberMount from './EmberMount.vue';
</script>

<template>
  <!-- ember-demo: the docs smoke check finds demos by this class -->
  <div class="hero-demo ember-demo">
    <ClientOnly>
      <EmberMount name="showcase" />
    </ClientOnly>
  </div>
</template>
