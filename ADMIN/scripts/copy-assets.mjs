// Copies the Flutter app's bundled images so the dashboard can preview items
// whose imageUrl is an app asset ("assets/images/…"), and lists them so the
// admin can pick one.
import { cpSync, existsSync, readFileSync, readdirSync, statSync, writeFileSync, mkdirSync } from "node:fs";
import { join, relative, sep } from "node:path";
import { fileURLToPath } from "node:url";

// fileURLToPath (not .pathname) so Windows paths like E:\\… work too.
const src = fileURLToPath(new URL("../../FRONTEND/assets/images", import.meta.url));
const dest = fileURLToPath(new URL("../public/assets/images", import.meta.url));

if (!existsSync(src)) {
  // Deploys upload only ADMIN/, with the images already copied in by the
  // deploy script: keep them.
  const index = join(dest, "index.json");
  if (existsSync(index) && readFileSync(index, "utf8").trim() !== "[]") {
    console.log("Using app images copied before upload");
    process.exit(0);
  }
  console.warn("App images not found, skipping:", src);
  mkdirSync(dest, { recursive: true });
  writeFileSync(join(dest, "index.json"), "[]");
  process.exit(0);
}

cpSync(src, dest, { recursive: true });

const list = [];
const walk = (dir) => {
  for (const name of readdirSync(dir)) {
    const p = join(dir, name);
    if (statSync(p).isDirectory()) walk(p);
    else if (/\.(jpe?g|png|webp)$/i.test(name) && !/^icon|logo/i.test(name)) {
      list.push("assets/images/" + relative(dest, p).split(sep).join("/"));
    }
  }
};
walk(dest);
writeFileSync(join(dest, "index.json"), JSON.stringify(list.sort()));
console.log(`Copied ${list.length} app images`);
