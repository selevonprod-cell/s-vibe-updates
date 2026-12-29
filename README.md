# s-vibe updates

Update feed for **s-vibe** audio plugins (VST3 / CLAP) by SELEVON.

Plugins read [`updates.json`](updates.json) to check for new versions. Installers are in [Releases](https://github.com/selevonprod-cell/s-vibe-updates/releases), and each one is verified by SHA-256. Plugin source code is not stored here.

<details>
<summary>Manifest format</summary>

```json
{
  "schema": 1,
  "updated": "YYYY-MM-DD",
  "report": { "url": "https://..." },
  "plugins": {
    "sv_<name>": {
      "name": "Spark",
      "about": { "ru": "...", "en": "..." },
      "hidden": false,
      "batch": true,
      "version": "X.Y.Z",
      "min_version": "X.Y.Z",
      "released": "YYYY-MM-DD",
      "changelog": { "ru": "...", "en": "..." },
      "downloads": { "win64": { "url": "https://...", "sha256": "..." } }
    }
  }
}
```

- `name`, `about`: shown when the plugin is not installed yet and is offered as new.
- `hidden`: a test plugin, never offered as new.
- `batch`: the installer can start other installers, so all updates need one Windows prompt.
- `min_version`: oldest version that can update in place.
- `report.url` (optional): where the About page sends messages to the developer.

</details>

<details>
<summary>Publishing</summary>

```sh
scripts/publish_update.sh sv_<name> X.Y.Z sv_<name>-X.Y.Z-setup.exe "<changelog ru>" "<changelog en>"
```

- `NAME`, `ABOUT_EN`, `ABOUT_RU`, `HIDDEN=1` before the command set the fields of the same name. They are kept for later releases. `batch` is detected.
- Release tag: `sv_<name>-X.Y.Z`. Tags are never reused.
- The manifest changes only after the uploaded file passes the SHA-256 check.
- `RELEASE=manual` updates the manifest only. Create the release by hand with the same tag and file name.

</details>
