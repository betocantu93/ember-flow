import { defineConfig } from '@playwright/test';
import { sharedConfigWithPort } from './playwright.shared.config';

const shared = sharedConfigWithPort({ port: 4200, framework: 'ember' });

// `playwright.shared.config.ts` is vendored verbatim; local-only tweaks go here.
// PLAYWRIGHT_CHROMIUM_PATH lets a machine with a preinstalled Chromium skip `playwright install`.
const chromiumPath = process.env.PLAYWRIGHT_CHROMIUM_PATH;

export default defineConfig({
  ...shared,
  projects: shared.projects?.map((project) =>
    chromiumPath && project.name === 'chromium'
      ? { ...project, use: { ...project.use, launchOptions: { executablePath: chromiumPath } } }
      : project,
  ),
});
