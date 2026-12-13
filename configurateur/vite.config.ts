import { defineConfig } from 'vite'
import vue from '@vitejs/plugin-vue'
import { viteSingleFile } from 'vite-plugin-singlefile'

// Build en un seul fichier HTML (dist/index.html), ouvrable sans serveur.
export default defineConfig({
  base: './',
  plugins: [vue(), viteSingleFile()],
  build: { chunkSizeWarningLimit: 4000 },
})
