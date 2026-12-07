import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";
import { defineConfig } from "vite";
import { svelte } from "@sveltejs/vite-plugin-svelte";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const flappyNodeModules = path.resolve(__dirname, "node_modules/flappy-board");
const flappyCache = path.resolve(__dirname, ".cache/flappy-board");
const flappyBuilt = fs.existsSync(path.join(flappyNodeModules, "dist/index.js"));
const flappyEntry = flappyBuilt
  ? path.join(flappyNodeModules, "dist/index.js")
  : path.join(flappyCache, "src/lib/index.ts");
const flappyNeonCss = flappyBuilt
  ? path.join(flappyNodeModules, "dist/themes/neon.css")
  : path.join(flappyCache, "src/lib/themes/neon.css");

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
  resolve: {
    alias: [
      { find: "flappy-board/themes/neon.css", replacement: flappyNeonCss },
      { find: /^flappy-board$/, replacement: flappyEntry },
    ],
  },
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
