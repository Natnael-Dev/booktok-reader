# BookTok site

The landing page for the app: one static page built with SvelteKit.

You need Node.js 22 to 24 and [pnpm](https://pnpm.io). From this folder:

```sh
pnpm install
pnpm dev       # http://localhost:5173
pnpm test      # unit tests
pnpm check     # Svelte and TypeScript checks
pnpm build     # static files in build/
```

- `src/routes/+page.svelte` is the page, and `src/routes/site.css` its styles.
- `src/lib/site.js` runs the interactive demos.
- `src/lib/release.js` decides whether to show a download link. Set
  `VITE_BOOKTOK_APK_URL` to an HTTPS address when building to turn it on.
- `test/browser_smoke.py` checks the running page in a browser. It needs Python
  with Playwright, and the page served at `http://127.0.0.1:5173`.

`wrangler.jsonc` is the Cloudflare configuration for serving `build/`.
