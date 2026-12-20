#!/usr/bin/env bash
# Fetch the lawyer-maintained imprint and privacy policy from the eRecht24
# legal-texts API (v2) into data/erecht24/, where the Hugo templates pick them
# up. Run before every build, local or in CI.
#
#   scripts/fetch-erecht24.sh              # fail if the texts cannot be fetched
#   scripts/fetch-erecht24.sh --optional   # warn and carry on (for hugo serve)
#
# Credentials, in order of precedence:
#   $ERECHT24_API_KEY     or  .config/ERECHT24_API_KEY     (your project key)
#   $ERECHT24_PLUGIN_KEY  or  .config/ERECHT24_PLUGIN_KEY  (developer key)
#
# Language: $ERECHT24_LANG, "en" (default) or "de". The other language is
# fetched too and kept in the data file, so switching costs nothing.
#
# Neither key is ever passed on curl's command line — both go into a curl
# config file with mode 600, so they stay out of the runner's process list.

set -euo pipefail

API="https://api.e-recht24.de/v2"
DOCS=(imprint privacyPolicy)
LANG_WANTED="${ERECHT24_LANG:-en}"

# eRecht24's published demo developer key. It works, but it is theirs, not
# ours: it can be rate-limited or withdrawn without notice. Request your own
# developer key from eRecht24 and put it in ERECHT24_PLUGIN_KEY.
DEMO_PLUGIN_KEY="3jh4uhn8u69i97kj9timk466748996ikhkjhlk67plli08lhkijgh8z4363gr53v"

optional=0
[ "${1:-}" = "--optional" ] && optional=1

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="${root}/data/erecht24"

note() { printf '%s\n' "$*" >&2; }
die() {
  note "eRecht24: $*"
  if [ "${optional}" -eq 1 ]; then
    note "eRecht24: carrying on with the fallback texts in content/ (--optional)."
    exit 0
  fi
  exit 1
}

# Read a credential from the environment or from .config/<name>.
read_key() {
  local name="$1" value="${!1:-}"
  if [ -z "${value}" ] && [ -r "${root}/.config/${name}" ]; then
    value="$(tr -d '[:space:]' < "${root}/.config/${name}")"
  fi
  printf '%s' "${value}"
}

api_key="$(read_key ERECHT24_API_KEY)"
plugin_key="$(read_key ERECHT24_PLUGIN_KEY)"

if [ -z "${api_key}" ]; then
  die "no API key. Set ERECHT24_API_KEY or write it to .config/ERECHT24_API_KEY."
fi
if [ -z "${plugin_key}" ]; then
  plugin_key="${DEMO_PLUGIN_KEY}"
  note "eRecht24: no developer key set, using eRecht24's public demo key."
fi

case "${LANG_WANTED}" in
  en|de) ;;
  *) die "ERECHT24_LANG must be 'en' or 'de', not '${LANG_WANTED}'." ;;
esac

tmp="$(mktemp -d)"
trap 'rm -rf "${tmp}"' EXIT

# Keys live here and nowhere else a process listing can reach.
( umask 077
  printf 'header = "eRecht24-api-key: %s"\n' "${api_key}"
  printf 'header = "eRecht24-plugin-key: %s"\n' "${plugin_key}"
  printf 'silent\nshow-error\nfail-with-body\nno-location\nmax-time = 30\nretry = 2\nretry-delay = 3\n'
) > "${tmp}/curl.conf"

mkdir -p "${out}"

for doc in "${DOCS[@]}"; do
  code="$(curl -K "${tmp}/curl.conf" \
            -o "${tmp}/${doc}.raw" -w '%{http_code}' \
            "${API}/${doc}" || true)"

  if [ "${code}" != "200" ]; then
    detail="$(python3 -I -c '
import json, sys
try:
    d = json.load(open(sys.argv[1]))
except Exception:
    sys.exit()
print(d.get("message") or d.get("message_de") or "")
' "${tmp}/${doc}.raw" 2>/dev/null || true)"
    case "${code}" in
      401) die "${doc}: HTTP 401 — key rejected. ${detail}" ;;
      404) die "${doc}: HTTP 404 — no such document in the project. ${detail}" ;;
      000) die "${doc}: could not reach ${API}." ;;
      *)   die "${doc}: HTTP ${code}. ${detail}" ;;
    esac
  fi

  python3 -I - "${tmp}/${doc}.raw" "${tmp}/${doc}.json" "${doc}" "${LANG_WANTED}" <<'PY' || die "${doc}: unusable response."
import datetime, json, sys

raw, dest, doc, lang = sys.argv[1:5]
with open(raw, encoding="utf-8") as fh:
    d = json.load(fh)

html = (d.get(f"html_{lang}") or "").strip()
other = "de" if lang == "en" else "en"
used = lang
if not html:
    html = (d.get(f"html_{other}") or "").strip()
    used = other
    print(f"eRecht24: {doc} has no {lang} text, falling back to {other}.",
          file=sys.stderr)
if not html:
    print(f"eRecht24: {doc} came back without any text.", file=sys.stderr)
    sys.exit(1)

modified = (d.get("modified") or "").strip()
try:
    modified_date = datetime.date.fromisoformat(modified[:10]).isoformat()
except ValueError:
    modified_date = ""

warnings = (d.get("warnings") or "").strip()
if warnings:
    print(f"eRecht24: {doc} carries a warning: {warnings}", file=sys.stderr)

out = {
    "document": doc,
    "language": used,
    "html": html,
    "html_de": (d.get("html_de") or "").strip(),
    "html_en": (d.get("html_en") or "").strip(),
    "created": (d.get("created") or "").strip(),
    "modified": modified,
    "modified_date": modified_date,
    "warnings": warnings,
    "fetched_at": datetime.datetime.now(datetime.timezone.utc)
                          .strftime("%Y-%m-%dT%H:%M:%SZ"),
}
with open(dest, "w", encoding="utf-8") as fh:
    json.dump(out, fh, ensure_ascii=False, indent=1, sort_keys=True)
    fh.write("\n")

print(f"eRecht24: {doc} ok — {len(html)} characters, {used}, "
      f"revised {modified or 'unknown'}.", file=sys.stderr)
PY

  mv "${tmp}/${doc}.json" "${out}/${doc}.json"
done

note "eRecht24: wrote $(printf '%s ' "${DOCS[@]}")to data/erecht24/."
