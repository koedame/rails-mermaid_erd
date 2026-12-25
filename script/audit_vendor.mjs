// Checks the JS bundles in lib/templates/vendor/ against what npm publishes,
// then against npm's advisory database. They are plain files, so
// bundler-audit and `npm audit` on the Tailwind lock file never see them and
// Dependabot does not either.
//
//   node script/audit_vendor.mjs        # Node 20.11+, needs network
//
// script/licenses/bundles.json is the one place that names the bundled
// versions and, for each bundle, the file of the npm package it is a copy of
// (`upstream`). This script first fetches each of those packages with
// `npm pack` (npm checks the tarball against the registry's integrity hash)
// and fails unless the vendored file is byte-for-byte that file, so the
// audit is about what is shipped and CHECKSUMS.txt cannot be rewritten to
// match a file that npm never published. Then it installs exactly those
// versions into a throwaway project and runs `npm audit --audit-level=moderate`.
// The exit status is npm's.

import { spawnSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";

const root = path.resolve(import.meta.dirname, "..");
const vendor = path.join(root, "lib/templates/vendor");
const bundles = JSON.parse(fs.readFileSync(path.join(root, "script/licenses/bundles.json"), "utf8"));
const names = ["mermaid", "vue"];

const dir = fs.mkdtempSync(path.join(os.tmpdir(), "audit-vendor-"));
const npm = (args, options = {}) => spawnSync("npm", args, { cwd: dir, stdio: "inherit", ...options });

try {
  let differs = false;
  for (const name of names) {
    const { version, file, upstream } = bundles[name];
    const unpacked = path.join(dir, name);
    fs.mkdirSync(unpacked);
    const pack = npm(["pack", `${name}@${version}`, "--silent", "--ignore-scripts", "--pack-destination", unpacked], {
      stdio: ["ignore", "pipe", "inherit"],
      encoding: "utf8",
    });
    if (pack.status !== 0) process.exit(pack.status ?? 1);
    const tarball = path.join(unpacked, pack.stdout.trim().split("\n").pop());
    const untar = spawnSync("tar", ["-xzf", tarball, "-C", unpacked], { stdio: "inherit" });
    if (untar.status !== 0) process.exit(untar.status ?? 1);

    const published = fs.readFileSync(path.join(unpacked, "package", upstream));
    if (!published.equals(fs.readFileSync(path.join(vendor, file)))) {
      console.error(`${file} is not the ${upstream} of ${name}@${version}, the package script/licenses/bundles.json names`);
      differs = true;
    }
  }
  if (differs) process.exit(1);

  const dependencies = Object.fromEntries(names.map((name) => [name, bundles[name].version]));
  fs.writeFileSync(path.join(dir, "package.json"), JSON.stringify({ name: "audit-vendor", private: true, dependencies }));
  const install = npm(["install", "--package-lock-only", "--ignore-scripts", "--no-fund"]);
  if (install.status !== 0) process.exit(install.status ?? 1);
  console.log(`Auditing ${Object.entries(dependencies).map(([n, v]) => `${n}@${v}`).join(" and ")}`);
  process.exitCode = npm(["audit", "--audit-level=moderate"]).status ?? 1;
} finally {
  fs.rmSync(dir, { recursive: true, force: true });
}
