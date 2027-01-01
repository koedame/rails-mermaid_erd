# Vendored front-end assets

The two minified JS bundles and the stylesheet in this directory are
inlined into the generated `index.html` by `lib/tasks/mermaid_erd.rake`
so the output works offline and is unaffected by upstream CDN outages
(see issue #85).

What is inside them is redistributed under the licenses listed in
`LICENSES.md` (MIT, ISC, BSD-3-Clause, Apache-2.0 and a few others). That
file carries the copyright notices and permission texts these licenses ask
for. It is generated, and `lib/tasks/mermaid_erd.rake` copies it into the
head of every generated `index.html`; see "Licenses" below.

## JS bundles

| File | npm package | File in the package | Version |
| ---- | ----------- | ------------------- | ------- |
| `mermaid.min.js` | `mermaid@11.17.2` | `dist/mermaid.min.js` | Mermaid 11.17.2 |
| `vue.global.prod.min.js` | `vue@3.5.44` | `dist/vue.global.prod.js` | Vue 3.5.44 (production build) |

Each file is a byte-for-byte copy of a file in the npm package, as
published. Take it from the npm tarball (npm checks the tarball against the
registry's integrity hash), not from a CDN that serves or re-minifies it.
To refresh, re-run the equivalent of:

```sh
cd "$(mktemp -d)"
npm pack mermaid@11.17.2 vue@3.5.44 --ignore-scripts
mkdir mermaid vue
tar -xzf mermaid-11.17.2.tgz -C mermaid
tar -xzf vue-3.5.44.tgz -C vue
cp mermaid/package/dist/mermaid.min.js  "$OLDPWD/mermaid.min.js"
cp vue/package/dist/vue.global.prod.js  "$OLDPWD/vue.global.prod.min.js"
cd - && sha256sum *.js
```

Then update the table above, the versions (and `upstream`, if the file
moved) in `script/licenses/bundles.json`, and `CHECKSUMS.txt`, and
regenerate the license list (see "Licenses" below). Bumping
Mermaid across a major version (9 → 10 → 11) requires updating
`lib/templates/index.html.erb` because the render API became async in
Mermaid 10. Bumping Vue across a major may require Composition API
adjustments.

The `audit` workflow runs `node script/audit_vendor.mjs` on pull requests that touch these files, on pushes, and every week. Bundler-audit and Dependabot do not see plain files, so the script takes the versions and the `upstream` file names from `script/licenses/bundles.json`, fetches those packages with `npm pack`, fails unless each bundle is byte-for-byte the published file, and runs `npm audit --audit-level=moderate` on them. `CHECKSUMS.txt` lives in this repository and is rewritten together with a bundle, so only this comparison ties a bundle to what npm published. When the audit fails, refresh the bundle as above to a release that fixes the advisory, and set the same version in `bundles.json`.

## Stylesheet (`tailwind.css`)

`tailwind.css` is not downloaded. It is built from the viewer's markup
with the official Tailwind CSS command-line tool, and the result is
checked in so that gem users never need Node. The inputs live outside the
gem, in `script/tailwind/`:

| File | Purpose |
| ---- | ------- |
| `package.json` / `package-lock.json` | Pins `tailwindcss` and `@tailwindcss/cli` 4.3.3, `@tailwindcss/forms` 0.5.11 and `@tailwindcss/typography` 0.5.20 (all MIT) |
| `input.css` | The Tailwind 4 configuration, which is CSS: `@source` lists `lib/templates/index.html.erb` and `lib/assets/logo.svg` as the files scanned for class names (`source(none)` turns off scanning of everything else), `@plugin` enables the two plugins, and `@theme` and `@layer base` keep what Tailwind 3.1 rendered (see below) |

`package.json` also overrides `@parcel/watcher` to 2.6.0. `@tailwindcss/cli` 4.3.1 and later pin 2.5.1, which pulls in `micromatch` and `braces` (GHSA-vfj7-8cjw-p6xm, no patched `braces` release). The watcher is only used by `--watch`; drop the override once the CLI depends on a release without `micromatch`.

`package.json` also overrides `postcss-selector-parser` to `^7.1.8`. `@tailwindcss/typography` 0.5.20 pins 6.0.10 exactly, which parses a flat selector in quadratic time (Dependabot alert 151, medium), and 7.1.6 and 7.1.7 have a similar quadratic case (GHSA-67xj-gfww-g738, fixed in 7.1.8). The build output is byte-identical with 7.1.6 and with 7.2.1 (the version in the lockfile), so drop the override once typography depends on 7.1.8 or later.

Tailwind 4 changed a few defaults the viewer relied on, so `input.css` puts them back and the stylesheet renders as it did with Tailwind 3.1.8 (checked by comparing the computed style of every element and screenshots, before and after):

- the default sans font stack and the colours the template uses (`@theme`; Tailwind 4 recoloured its palette in oklch)
- the border colour (gray-200 instead of `currentColor`) and the pointer cursor on buttons (`@layer base`)

Two template classes follow from Tailwind 4 too. Write a bare `ring` as `ring-3` (it is 1px now). The forms plugin styles checkboxes and radios in the base layer, where a utility such as `border-gray-300` wins over its `:checked` rule, so those inputs carry `checked:border-transparent`.

To rebuild after changing a class in the template (or a pinned version):

```sh
cd script/tailwind
npm ci
npm run build          # writes lib/templates/vendor/tailwind.css
sha256sum ../../lib/templates/vendor/tailwind.css
```

Then update `CHECKSUMS.txt` and regenerate the license list. The CLI finds a class only when it appears
in the template as a complete string. A class name assembled at runtime
(`'bg-' + color`) is not found, so write the whole class out or list it in
`@source inline("…")` in `script/tailwind/input.css`. Every class the template builds in a
`:class` binding is already written out in full.

After a refresh, regenerate `docs/example.html` per `RELEASE.md`.

## Licenses (`LICENSES.md`)

`LICENSES.md` is not written by hand. After any change to `mermaid.min.js`,
`vue.global.prod.min.js`, `tailwind.css` (including a new Tailwind package
version), or the inline Heroicons icons in the template, rebuild it:

```sh
node script/licenses/generate.mjs     # Node 18+, needs network
```

It downloads the packages into a temporary directory and writes the name,
version, license, copyright notice and permission text of each. What it
treats as "in the bundle":

| File | Source of the package list |
| ---- | -------------------------- |
| `mermaid.min.js` | `dist/mermaid.min.js.map` of the npm package, after checking that npm's `dist/mermaid.min.js` is byte-for-byte the vendored file. The parser that Mermaid bundles from a sibling package is found by its chunk file names, and its own third-party code (langium, chevrotain, ...) is read from the chunks' maps |
| `vue.global.prod.min.js` | The `vue` package and the `@vue/*` packages of the global build, listed in `script/licenses/bundles.json` |
| `tailwind.css` | `tailwindcss` and `@tailwindcss/forms` from `script/tailwind/package.json` |
| the template | Heroicons (inline SVG), version in `bundles.json` |

`script/licenses/bundles.json` also holds the two choices a package cannot
tell us: which license we take from a dual-licensed package
(`licenseChoice`; DOMPurify is MPL-2.0 OR Apache-2.0 and we take
Apache-2.0), and the license of a package that declares none
(`declaredLicense`; set it only after reading its license file). The script
stops when a package is GPL, LGPL or AGPL, declares no license that is
known, or has no license file. If it stops for GPL, LGPL or AGPL, report it
instead of working around it.

Update the Mermaid or Vue version in `bundles.json` together with the table
above. `spec/rails-mermaid_erd/rake_task_spec.rb` fails when the SHA-256
values in `LICENSES.md` differ from `CHECKSUMS.txt` or from the files, so a
bundle that was replaced without regenerating the list is caught.
