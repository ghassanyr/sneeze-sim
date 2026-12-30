// Prints a checksum for each script, to compare the repo with Studio.
// Run: node tools/checksums.mjs
import { readFileSync, readdirSync, statSync } from "node:fs";
import { join } from "node:path";

function files(dir) {
  return readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    return statSync(path).isDirectory() ? files(path) : path.endsWith(".luau") ? [path] : [];
  });
}

for (const path of files("src")) {
  const bytes = Buffer.from(readFileSync(path, "utf8").replaceAll("\r", "").trim(), "utf8");
  let hash = 5381;
  for (const byte of bytes) hash = (hash * 33 + byte) % 4294967296;
  console.log(path.replaceAll("\\", "/"), bytes.length, hash);
}
