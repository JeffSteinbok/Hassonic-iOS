# Setup: the `hassonic` folder on Home Assistant

Everything the app reads of yours lives in one folder on Home Assistant,
`/config/www/hassonic/`. Home Assistant serves `/config/www` at `/local/`
without a login, so the folder is at `/local/hassonic/`.

```
/config/                      # Home Assistant's config folder
├── configuration.yaml
└── www/
    └── hassonic/             # copy this one folder in
        ├── dashboard.yaml    # the dashboard: /local/hassonic/dashboard.yaml
        ├── rooms/            # room pictures: /local/hassonic/rooms/<file>
        └── apps/             # TV app logos: /local/hassonic/apps/<file>
```

| What | Path on Home Assistant | Path in the dashboard |
|---|---|---|
| Dashboard | `/config/www/hassonic/dashboard.yaml` | (the app's **Dashboard file**, `hassonic/dashboard.yaml`) |
| Room picture | `/config/www/hassonic/rooms/kitchen.png` | `image: /local/hassonic/rooms/kitchen.png` |
| TV app logo | `/config/www/hassonic/apps/netflix.png` | `image: /local/hassonic/apps/netflix.png` |

The connect screen's **Dashboard file** is the dashboard's path under
`/local/`, and each server keeps its own. It accepts subfolders; `.yaml` is
added if left off, and a leading `/local/`, `www/` or `/config/www/` is dropped. A Debug build
reads `<name>-dev.yaml` beside it.

## Install

1. **Open your Home Assistant config folder**, with whichever you have:
   - the **File editor** or **Studio Code Server** add-on (Settings → Add-ons),
   - the **Samba share** add-on, then `smb://<home-assistant>/config` in Finder,
   - or SSH (the **Terminal & SSH** add-on): it's `/config`.
2. **Copy the `hassonic` folder into `/config/www/`**, making `www` next to
   `configuration.yaml` if there isn't one. No folder yet? Make
   `www/hassonic/` and put `dashboard.yaml` in it: sign in, and the app's **No
   dashboard found** screen offers **Make a Starter Dashboard**, which writes
   one from your own devices (lights, thermostats, covers, alarms, people,
   and a Spotify account with your speakers) to copy or share. It's also
   under Settings → Dashboard Configuration.
3. **Restart Home Assistant if you just created `www`** (Settings → System →
   Restart). It only serves `/local/` for a folder that existed when it
   started; skipping this is the usual reason for "a web page instead of the
   dashboard YAML".
4. **Check it's served:** open
   `https://<your-home-assistant>/local/hassonic/dashboard.yaml` in a browser.
   You should see the YAML, not a login or error page.
5. **Pull down on any page in Hassonic** to load it. It also reloads on
   launch and when the app comes back to the foreground.

Changes later are edits to the files followed by a pull-to-refresh; no
restart is needed after the first.

## What the app keeps

The app keeps the last file that fetched and validated. If a new one is
invalid or the server returns an error, it keeps the last good one and shows a
warning naming the problem (see [Troubleshooting](troubleshooting.md)). A
network failure keeps it without a warning. Until the first good fetch it uses
the example bundled with the app, and if Home Assistant says there's no such
file, it shows No dashboard found instead.

> **Files in `www` are public** to anyone who can reach your Home Assistant.
> The dashboard holds entity IDs and names, no secrets, but don't put anything
> in it you wouldn't want seen. The same goes for room pictures.

<!-- nav -->
---

[Back to index](README.md) · [Structure](structure.md) →
