# trapez.chat — website

The static site behind [trapez.chat](https://trapez.chat), built with
[Hugo](https://gohugo.io/) and deployed by GitHub Actions.

The product itself lives in
[trapez-chat-client](https://github.com/trapez-project/trapez-chat-client).

## Principles this site is held to

- **Nothing is loaded from a third party.** Fonts, CSS and images are served
  from trapez.chat. No CDN, no font service, no embedded media, no analytics.
- **No cookies and no storage.** Nothing on the visitor's machine is written
  or read.
- **No JavaScript is required.** The page is HTML and CSS.

A platform that sells data sovereignty cannot ask its visitors to accept
Google Fonts on the way in. `just check` reports any outbound address that
creeps into the build.

## Working on it

Requires Hugo **extended** 0.146 or newer (the site is built and deployed with
0.172.4, the same version pinned in the workflow).

```bash
just serve     # live preview on http://localhost:1313
just build     # production build into public/
just check     # build, then report placeholders and third-party addresses
just og        # rebuild static/og.png from og/og.html (needs google-chrome)
```

`og/og.html` is the source of the link preview card: it is rendered to
`static/og.png` at 1200×630 with headless Chrome and committed, so the CI
needs no browser. It uses the site's own font and colours, so a change to the
brand means re-running `just og`.

Installing current Hugo on Ubuntu — the distribution package lags behind:

```bash
cd /tmp
curl -LO https://github.com/gohugoio/hugo/releases/download/v0.172.4/hugo_extended_0.172.4_linux-amd64.deb
echo "2a3a7b59981575b740f3356a4a3e1977a93d17bdd992420da37b4334b745a00c  hugo_extended_0.172.4_linux-amd64.deb" | sha256sum -c -
sudo apt install ./hugo_extended_0.172.4_linux-amd64.deb
sudo apt-mark hold hugo
```

## Where the content is

| What | File |
|---|---|
| All home page copy | `content/_index.md` (front matter) |
| Imprint | `content/imprint.md` |
| Privacy statement | `content/privacy.md` |
| Design tokens and all styling | `assets/css/main.css` |
| Page structure | `layouts/` |

The home page carries no body text: every string is a front-matter field, so
copy can be edited without touching HTML.

## Typography

Archivo, a variable font, self-hosted and subset to Latin and Latin Extended
under the SIL Open Font License 1.1 (`static/fonts/Archivo-OFL.txt`). Headings
use the font's **width** axis rather than a second typeface. Regenerate the
subsets with `just fonts`.

## Deployment

Every push to `main` triggers `.github/workflows/deploy.yml`, which builds the
site and rsyncs `public/` to the web root on `web1.yammix.de`.

A few properties of that server are worth knowing before changing the workflow:

- The deploy key is restricted to **`rrsync -wo`**: write-only, rooted at the
  document root, **no shell**. There is no way to run a command on the server,
  so the build happens entirely in CI.
- Paths are relative to the document root, and `..` is rejected.
- `--delete` is used on purpose: `public/` is the complete truth of what the
  document root contains. Anything placed there by hand disappears on the next
  deploy.
- The server's host key is pinned in the workflow, so
  `StrictHostKeyChecking` stays on. It is public information, not a secret.

### Secrets

| Name | Contents | Required |
|---|---|---|
| `TRAPEZ_DEPLOY_KEY` | the private ED25519 deploy key, complete with header and footer lines | yes |
| `TRAPEZ_BASIC_AUTH` | `user:password` of the basic-auth curtain | no |

While the site sits behind the basic-auth curtain, an unauthenticated request
answers 401, which is not a failure. The smoke test knows this: it accepts 200
or 401 on the start page, always checks the redirects (they are not behind the
curtain), and runs the content checks only if it can get through — either
because the site is public or because `TRAPEZ_BASIC_AUTH` is set. Those
credentials are written to a netrc file in the runner's temporary directory and
removed afterwards, so they never stand in curl's command line. Delete the
secret once the curtain comes down.

The workflow verifies the key's fingerprint against the expected one before
using it, and fails with a clear message if the wrong key is stored.

## Legal pages

Imprint and privacy statement are complete, and `just check` reports no
remaining placeholders. Both describe real facts, so they have to be kept in
step with reality:

- The privacy statement describes the server as configured: shortened IP
  addresses in the access log, full IP addresses in the shared nginx error
  log, 15 and 14 day retention, encrypted backups restorable for up to a
  year. If any of that changes on the server, this page changes with it.
- The imprint names Tanja Dreuw's sole proprietorship as the provider, which
  is where the trade licence, liability insurance and broadcasting fee
  already sit, and Peter Dreuw as responsible for content. If the project
  ever moves to another entity, this page moves with it.
- There is deliberately no link to the EU online dispute resolution platform:
  it was shut down on 20 July 2025 when Regulation (EU) 2024/3228 repealed
  Regulation (EU) 524/2013, and a link to it now counts as a defect rather
  than a requirement.

## Licence

Site content © Trapez. The Hugo templates and stylesheet are published under
Apache 2.0, matching the client. Archivo is under the SIL OFL 1.1.
