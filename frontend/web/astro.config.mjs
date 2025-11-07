// @ts-check
import { defineConfig } from 'astro/config';
import node from '@astrojs/node';

// https://astro.build/config
export default defineConfig({
  output: 'server',
  adapter: node({
    mode: 'standalone',
  }),
  compressHTML: false,
  server: {
    port: 3000,
    host: '0.0.0.0',
  },
  redirects: {
    '/': '/chat',
  },
});
