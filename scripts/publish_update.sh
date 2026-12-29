#!/usr/bin/env bash
# Usage: publish_update.sh <plugin-id> <version> <plugin-id>-<version>-setup.exe <changelog-ru> <changelog-en>
# Uploads the installer as a GitHub release, checks the uploaded file, then points updates.json at it and pushes to main.
# A tag is never reused. If anything fails before the push is through, the new release is deleted again.
# RELEASE=manual: for a session that may not create releases. Only updates.json is written; the release is made by hand with the same
# tag and file name (the script prints the link). A file that is already there must match; plugins refuse any other file by its SHA-256.
# Optional, kept from the last release when not set: NAME="Spark" (name on screen), ABOUT_EN / ABOUT_RU (one line, shown when the plugin is offered
# as new), HIDDEN=1 (a test plugin: never offered as new; HIDDEN=0 shows it again).
# REST only (gh api), so it also works where GitHub GraphQL is not available.
set -euo pipefail
[ $# = 5 ] || { sed -n '2,10p' "$0"; exit 2; }
PLUGIN="$1"; VER="$2"; EXE="$3"; RU="$4"; EN="$5"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REPO="selevonprod-cell/s-vibe-updates"
TAG="${PLUGIN}-${VER}"
ASSET="${TAG}-setup.exe"
die() { echo "error: $*" >&2; exit 1; }

[[ "$PLUGIN" =~ ^sv_[a-z0-9_-]+$ ]] || die "plugin id must look like sv_<name>"
[[ "$VER" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || die "version must be X.Y.Z"
[ -s "$EXE" ] || die "no file $EXE"
[ "$(basename "$EXE")" = "$ASSET" ] || die "the installer must be named $ASSET"
[ "$(head -c 2 "$EXE")" = MZ ] || die "$EXE is not a Windows program"
# the version inside the plugin files (SVUI_BUILD_TAG, ui kit 0.18.0): other plugins of the line read it to find updates
TAGS="$(grep -aoE "SVID\|${PLUGIN}\|[0-9.]+\|" "$EXE" | sort -u || true)"
if [ -z "$TAGS" ]; then echo "warning: no build tag in the plugin (older than ui kit 0.18.0): its version is known only from the installer's registry entry" >&2
elif [ "$TAGS" != "SVID|${PLUGIN}|${VER}|" ]; then die "the plugin inside is $TAGS, not $VER"; fi
BATCH=0; grep -aq "SVSETUP-BATCH-1" "$EXE" && BATCH=1   # the installer can start others: one Windows prompt for all updates
[ -z "$(git -C "$REPO_DIR" status --porcelain -- updates.json)" ] || die "updates.json has uncommitted changes"
git -C "$REPO_DIR" fetch -q origin main
git -C "$REPO_DIR" merge -q --ff-only FETCH_HEAD
MANUAL="${RELEASE:-}"
[ "$MANUAL" = manual ] || [ -z "$(git -C "$REPO_DIR" ls-remote origin "refs/tags/$TAG")" ] || die "tag $TAG already exists: publish a new version"
SHA="$(sha256sum "$EXE" | cut -d' ' -f1)"
URL="https://github.com/${REPO}/releases/download/${TAG}/${ASSET}"

# version only moves forward; everything else in the manifest (other plugins, "report") stays as it is
python3 -I - "$REPO_DIR/updates.json" "$PLUGIN" "$VER" "$RU" "$EN" "$URL" "$SHA" "$BATCH" "${NAME:-}" "${ABOUT_EN:-}" "${ABOUT_RU:-}" "${HIDDEN:-}" <<'PY'
import json, sys, datetime
path, plugin, ver, ru, en, url, sha, batch, name, about_en, about_ru, hidden = sys.argv[1:13]
d = json.load(open(path, encoding="utf-8"))
old = d["plugins"].get(plugin, {})
num = lambda v: [int(x) for x in v.split(".")]
if old and num(ver) <= num(old["version"]):
    sys.exit(f"error: {plugin} is already at {old['version']}")
today = datetime.date.today().isoformat()
entry = {"name": name or old.get("name") or plugin[3:].capitalize()}
about = dict(old.get("about", {}))
if about_en: about["en"] = about_en
if about_ru: about["ru"] = about_ru
if about: entry["about"] = about
if hidden == "1" or (hidden == "" and old.get("hidden")): entry["hidden"] = True
if batch == "1": entry["batch"] = True
if not about and "hidden" not in entry and not old: print("warning: no ABOUT_EN: the plugin is offered as new without a description", file=sys.stderr)
entry.update({
    "version": ver,
    "min_version": old.get("min_version", "0.0.0"),
    "released": today,
    "changelog": {"ru": ru, "en": en},
    "downloads": {"win64": {"url": url, "sha256": sha}},
})
d["plugins"][plugin] = entry
d["updated"] = today
with open(path, "w", encoding="utf-8") as f:
    json.dump(d, f, ensure_ascii=False, indent=2); f.write("\n")
PY

ID=""; DONE=""; HEAD0="$(git -C "$REPO_DIR" rev-parse HEAD)"
undo() {
  [ -n "$DONE" ] && return
  echo "undoing" >&2
  git -C "$REPO_DIR" reset -q --soft "$HEAD0"; git -C "$REPO_DIR" reset -q -- updates.json; git -C "$REPO_DIR" checkout -q -- updates.json
  if [ -n "$ID" ]; then
    gh api -X DELETE "repos/$REPO/releases/$ID" >/dev/null 2>&1 || echo "delete release $TAG by hand" >&2
    gh api -X DELETE "repos/$REPO/git/refs/tags/$TAG" >/dev/null 2>&1 || true
  fi
}
trap undo EXIT

if [ "$MANUAL" = manual ]; then
  if curl -fsSL "$URL" -o /tmp/$ASSET.check 2>/dev/null; then [ "$(sha256sum < /tmp/$ASSET.check | cut -d" " -f1)" = "$SHA" ] || die "the file in the release differs from $EXE"
  else echo "NOT UPLOADED YET: https://github.com/$REPO/releases/new?tag=$TAG&title=$TAG  <- attach $ASSET"; fi
else
ID="$(gh api "repos/$REPO/releases" -f tag_name="$TAG" -f target_commitish=main -f name="$TAG" -f body="$EN

$RU" --jq .id)" || { ID=""; die "GitHub refused to create the release"; }
gh api -X POST "https://uploads.github.com/repos/$REPO/releases/$ID/assets?name=$ASSET" -H "Content-Type: application/octet-stream" --input "$EXE" --jq .state >/dev/null
for i in 1 2 3 4 5; do GOT="$(curl -fsSL "$URL" | sha256sum | cut -d' ' -f1 || true)"; [ "$GOT" = "$SHA" ] && break; sleep 3; done
[ "$GOT" = "$SHA" ] || die "the uploaded file differs from $EXE"
fi

git -C "$REPO_DIR" add updates.json
git -C "$REPO_DIR" commit -q -m "Release ${TAG}"
git -C "$REPO_DIR" push -q origin HEAD:main
DONE=1
echo "Published ${TAG} sha256=${SHA}"
