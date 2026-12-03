import { defineConfig } from 'vite';

// base relativa: funciona em qualquer subpasta (GitHub Pages, link de artefato, arquivo local servido)
export default defineConfig({
  base: './',
  build: { target: 'es2022', assetsInlineLimit: 0, chunkSizeWarningLimit: 3000 },
});
