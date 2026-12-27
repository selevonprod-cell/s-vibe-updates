#!/usr/bin/env bash
# Usage: publish_update.sh <plugin-id> <version> <zip-file> <changelog-ru> <changelog-en>
# Creates a GitHub release with the zip, updates updates.json, pushes to main.
set -euo pipefail
PLUGIN="$1"; VER="$2"; ZIP="$3"; RU="$4"; EN="$5"
REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
REPO="selevonprod-cell/s-vibe-updates"
TAG="${PLUGIN}-${VER}"
ASSET="$(basename "$ZIP")"
SHA="$(sha256sum "$ZIP" | cut -d' ' -f1)"
URL="https://github.com/${REPO}/releases/download/${TAG}/${ASSET}"

gh release create "$TAG" "$ZIP" --repo "$REPO" --title "$TAG" --notes "$RU / $EN"

python3 -I - "$REPO_DIR/updates.json" "$PLUGIN" "$VER" "$RU" "$EN" "$URL" "$SHA" <<'PY'
import json, sys, datetime
path, plugin, ver, ru, en, url, sha = sys.argv[1:8]
d = json.load(open(path, encoding="utf-8"))
d["plugins"][plugin] = {
    "version": ver,
    "min_version": d["plugins"].get(plugin, {}).get("min_version", ver),
    "released": datetime.date.today().isoformat(),
    "changelog": {"ru": ru, "en": en},
    "downloads": {"win64": {"url": url, "sha256": sha}},
}
d["updated"] = datetime.date.today().isoformat()
json.dump(d, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
PY

git -C "$REPO_DIR" add updates.json
git -C "$REPO_DIR" commit -m "Release ${TAG}"
git -C "$REPO_DIR" push origin HEAD:main
echo "Published ${TAG} sha256=${SHA}"
