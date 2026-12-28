# s-vibe-updates

Публичный манифест обновлений плагинов s-vibe.

- `updates.json`: текущие версии всех плагинов. Его читают плагины при открытии окна и по кнопке Check now на странице About.
- Установщики лежат в GitHub Releases: тег `<plugin>-<version>`, файл `<plugin>-<version>-setup.exe`.

Формат:

    {
      "schema": 1,
      "updated": "2026-12-28",
      "report": { "url": "https://script.google.com/macros/s/.../exec" },
      "plugins": {
        "sv_contour": {
          "version": "0.5.1",
          "min_version": "0.0.0",
          "released": "2026-12-28",
          "changelog": { "ru": "...", "en": "..." },
          "downloads": {
            "win64": { "url": "https://github.com/selevonprod-cell/s-vibe-updates/releases/download/sv_contour-0.5.1/sv_contour-0.5.1-setup.exe", "sha256": "..." }
          }
        }
      }
    }

- `min_version`: самая старая версия, которая может обновиться на месте.
- `report.url` (необязательно): куда страница About отправляет сообщения разработчику.

Публикация: `scripts/publish_update.sh <plugin-id> <version> <plugin-id>-<version>-setup.exe <changelog-ru> <changelog-en>`.
Если сессии нельзя создавать релизы: `RELEASE=manual scripts/publish_update.sh ...`, релиз с тем же тегом и файлом создаётся руками.
Скрипт не трогает существующие теги, сверяет загруженный файл по SHA-256 и меняет манифест только после этого.
