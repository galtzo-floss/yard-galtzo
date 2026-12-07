import path from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite";
import { svelte } from "@sveltejs/vite-plugin-svelte";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const outDir = path.resolve(
  __dirname,
  "../lib/yard/galtzo/templates/default/fulldoc/html"
);

export default defineConfig({
  plugins: [
    svelte({
      compilerOptions: {
        css: "external",
      },
    }),
  ],
  build: {
    outDir,
    emptyOutDir: false,
    cssCodeSplit: false,
    sourcemap: false,
    minify: true,
    lib: {
      entry: path.resolve(__dirname, "src/main.ts"),
      name: "YardGaltzo",
      formats: ["iife"],
      fileName: () => "js/yard_galtzo.js",
    },
    rollupOptions: {
      output: {
        assetFileNames: (assetInfo) => {
          if (assetInfo.names?.some((name) => name.endsWith(".css"))) {
            return "css/yard_galtzo.css";
          }
          return "assets/[name][extname]";
        },
      },
    },
  },
});
