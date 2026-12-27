# s-vibe-updates

Публичный манифест обновлений плагинов s-vibe.

- `updates.json` — текущие версии всех плагинов. Его читают плагины.
- Zip-архивы лежат в GitHub Releases (тег `<plugin>-<version>`).

Формат записи плагина:

    "sv_contour": {
      "version": "0.2.2",
      "min_version": "0.1.0",
      "released": "2026-12-27",
      "changelog": { "ru": "...", "en": "..." },
      "downloads": {
        "win64": { "url": "https://github.com/selevonprod-cell/s-vibe-updates/releases/download/sv_contour-0.2.2/sv_contour-0.2.2-win64.zip", "sha256": "..." }
      }
    }

Публикация: `scripts/publish_update.sh <plugin-id> <version> <zip> <changelog-ru> <changelog-en>`.
