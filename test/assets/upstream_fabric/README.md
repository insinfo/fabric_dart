# Upstream fabric.js build (diagnostic oracle only)

Unmodified build of fabric.js **7.5.0-beta.1** (MIT, see `LICENSE`), the
version this package ports:

- `index.min.js` — `dist/index.min.js` (UMD, sets `globalThis.fabric`)
- `fabric-extensions.min.js` — `dist-extensions/fabric-extensions.min.js`

Used only to classify golden mismatches (port bug vs platform difference):
`test/support/js_oracle.dart` (`renderUpstream`) and the e2e
`upstreamTest` (`test/e2e/app/upstream.html`). No committed test asserts
against it. Not shipped in the pub archive (`.pubignore`).
