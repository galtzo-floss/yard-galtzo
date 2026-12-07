# Third-Party Notices & Asset Provenance

`yard-galtzo` bundles pre-built CSS and JavaScript assets inside the RubyGem so
consumers can generate documentation offline without Node.js, npm credentials,
or a Svelte toolchain.

## Bundled Components & Assets

1. **flappy-board**
   - Source: <https://github.com/galtzo-floss/flappy-board>
   - Pinned revision: `dbca503a55bebb4feb20d8b3d68ef3dfcee1bb37`
   - Origin: Extracted from Palmyra (`9thBit-llc/palmyra`); MIT licensing
     authorized by the copyright owner.
   - License: MIT

2. **Svelte 5 runtime**
   - Source: <https://github.com/sveltejs/svelte>
   - Bundled into `yard_galtzo.js` to mount the compact `FlappyBoard` component
     in generated YARD HTML pages.
   - License: MIT

3. **Galtzo Design Tokens & Header Styles**
   - Source: Galtzo FLOSS (`galtzo.com` and `yard-galtzo`)
   - License: MIT

4. **Typography**
   - Uses system UI and system monospace font stacks only. No third-party font
     files are redistributed in this gem.

## Regenerating Built Assets

Maintainers regenerate `lib/yard/galtzo/templates/default/fulldoc/html/css/yard_galtzo.css`
and `lib/yard/galtzo/templates/default/fulldoc/html/js/yard_galtzo.js` from
`frontend/` using Node.js:

```bash
cd frontend
npm ci
npm run build
```
