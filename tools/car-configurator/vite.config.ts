import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import { viteSingleFile } from 'vite-plugin-singlefile'

// Single-file HTML build (dist/index.html), openable without a server.
export default defineConfig({
  base: './',
  plugins: [vue(), viteSingleFile()],
  build: { chunkSizeWarningLimit: 4000 },
})
