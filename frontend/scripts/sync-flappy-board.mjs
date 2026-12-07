import { execFileSync } from "node:child_process";
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const frontendDir = path.resolve(__dirname, "..");
const pkgJson = JSON.parse(
  fs.readFileSync(path.join(frontendDir, "package.json"), "utf8")
);

const nodeModulesDist = path.join(
  frontendDir,
  "node_modules/flappy-board/dist/index.js"
);
if (fs.existsSync(nodeModulesDist)) {
  console.log("[sync-flappy-board] Using built dist from node_modules/flappy-board.");
  process.exit(0);
}

const depSpec = pkgJson.dependencies?.["flappy-board"] || "";
const match = depSpec.match(/github:([^#]+)#([0-9a-f]{7,40})$/i);
if (!match) {
  console.error(
    `[sync-flappy-board] flappy-board has no dist/ and dependency spec is not a pinned GitHub SHA: ${depSpec}`
  );
  process.exit(1);
}

const [, repoSlug, rev] = match;
const repoUrl = `https://github.com/${repoSlug}.git`;
const cacheDir = path.join(frontendDir, ".cache/flappy-board");
const markerFile = path.join(cacheDir, ".pinned-rev");

if (
  fs.existsSync(markerFile) &&
  fs.readFileSync(markerFile, "utf8").trim() === rev &&
  fs.existsSync(path.join(cacheDir, "src/lib/index.ts"))
) {
  console.log(`[sync-flappy-board] Using cached flappy-board@${rev.slice(0, 7)}.`);
  process.exit(0);
}

fs.rmSync(cacheDir, { recursive: true, force: true });
fs.mkdirSync(path.dirname(cacheDir), { recursive: true });

console.log(`[sync-flappy-board] Fetching ${repoUrl} @ ${rev.slice(0, 7)}...`);
execFileSync("git", ["init", cacheDir], { stdio: "inherit" });
execFileSync("git", ["-C", cacheDir, "remote", "add", "origin", repoUrl], {
  stdio: "inherit",
});
execFileSync("git", ["-C", cacheDir, "fetch", "--depth", "1", "origin", rev], {
  stdio: "inherit",
});
execFileSync("git", ["-C", cacheDir, "checkout", "--detach", "FETCH_HEAD"], {
  stdio: "inherit",
});
fs.writeFileSync(markerFile, `${rev}\n`, "utf8");
console.log(`[sync-flappy-board] Ready at ${cacheDir}.`);
