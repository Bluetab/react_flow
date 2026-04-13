import { defineConfig } from "vite"
import react from "@vitejs/plugin-react"
import liveReactPlugin from "live_react/vite-plugin"
import tailwindcss from "@tailwindcss/vite"

export default defineConfig(({ mode }) => ({
  plugins: [react(), liveReactPlugin(), tailwindcss()],
  base: mode === "production" ? "/assets" : "",
  ssr: {
    noExternal: mode === "production"
  },
  build: {
    commonjsOptions: { transformMixedEsModules: true },
    outDir: "../priv/static/assets",
    emptyOutDir: true,
    sourcemap: true,
    rollupOptions: {
      input: {
        app: "./js/app.js"
      }
    }
  },
  optimizeDeps: {
    include: ["live_react", "phoenix", "phoenix_html", "phoenix_live_view"]
  },
  resolve: {
    alias: {
      "@": "/js"
    }
  }
}))
