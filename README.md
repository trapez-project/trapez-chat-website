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
just legal     # refresh the imprint and privacy texts from eRecht24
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
| Imprint | eRecht24 (fallback: `content/imprint.md`) |
| Privacy statement | eRecht24 (fallback: `content/privacy.md`) |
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
| `ERECHT24_API_KEY` | the eRecht24 project API key | yes |
| `ERECHT24_PLUGIN_KEY` | an eRecht24 developer key, if you have one | no |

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

The imprint and the privacy statement are **not written here**. They are
maintained in the eRecht24 account, where a lawyer keeps them current, and
`scripts/fetch-erecht24.sh` downloads them into `data/erecht24/` before every
build. `layouts/page.html` renders that HTML in place of the page body for any
page whose front matter carries an `erecht24:` key.

```bash
just legal      # refresh the texts now
just serve      # refreshes first, then previews
```

The script reads its credentials from the environment, or failing that from
`.config/` in the repository (which is git-ignored):

| | Environment | File |
|---|---|---|
| Project API key | `ERECHT24_API_KEY` | `.config/ERECHT24_API_KEY` |
| Developer key | `ERECHT24_PLUGIN_KEY` | `.config/ERECHT24_PLUGIN_KEY` |

Set `ERECHT24_LANG=de` to render the German texts instead; `en` is the default,
because the rest of the site is English. Both languages are stored in the data
file, so switching needs no new download. Neither key is ever passed on curl's
command line — they go into a curl config file with mode 600, so they stay out
of the process list, the same precaution the smoke test takes with the
basic-auth credentials.

### The developer key is borrowed

The eRecht24 API wants **two** keys: the project API key, which identifies the
account, and a developer (plugin) key, which tells eRecht24 which software is
asking. Without the second one the API answers 401 and returns nothing:

> Es wurde kein Entwickler-Schlüssel bei der Anfrage an die eRecht24
> Rechtstexte API übergeben.

We do not have our own developer key — eRecht24 only issues one after a signed
usage agreement. So the script falls back to the **public demo developer key
from the eRecht24 API documentation**. That works, and it has been tested
against the real texts of this project.

The risk is that the key is theirs, not ours: eRecht24 can throttle or
withdraw it at any time, and the deploy then fails until a key of our own is
in place. **Worth requesting a developer key from eRecht24.** Nothing else has
to change when it arrives — store it as the `ERECHT24_PLUGIN_KEY` secret and
the script picks it up.

### What the deploy guarantees

- The fetch step fails the workflow if eRecht24 cannot be reached or rejects a
  key. Nothing is deployed, and the previous build stays live — stale legal
  text already published is a better state than a build that silently falls
  back to the copies in `content/`.
- After the build, the workflow refuses to deploy unless both pages carry
  `data-legal-source="erecht24"`, so the fallback can never reach production
  unnoticed.
- The texts in `content/imprint.md` and `content/privacy.md` remain as a
  fallback for an offline `just serve`. They are **not** what visitors see and
  will drift out of date; treat the eRecht24 account as the source of truth.

### Two things to keep an eye on

- The privacy text is only as accurate as what the eRecht24 questionnaire was
  told. The server really does shorten IP addresses in the access log, keeps
  full addresses in the shared nginx error log, retains them for 15 and 14
  days, and holds encrypted backups for up to a year. If the generated text
  stops matching that, the answers in the eRecht24 project need correcting.
- The eRecht24 privacy text links to `https://www.hetzner.com`, the hoster's
  own privacy policy. That is a link, not a request, so the no-third-party
  principle holds — but it is allow-listed in `just check`, and a *new* domain
  appearing there means the generated text changed and deserves a look.

## Licence

Site content © Trapez. The Hugo templates and stylesheet are published under
Apache 2.0, matching the client. Archivo is under the SIL OFL 1.1.
