---
title: Setup
description: Install Hassonic, connect it to your Home Assistant and give it a dashboard.
---

# Set up Hassonic

Hassonic needs two things: a Home Assistant your iPhone can reach, and a
dashboard file on it that says what to show. This takes about ten minutes.

## What you need

**To use the app as it is:** an iPhone on iOS 26 or later, a Home Assistant
it can reach, and a `hassonic` folder with your dashboard in Home Assistant's
`/config/www`.
The app writes a starter dashboard from your own devices. No Mac, Xcode or
developer account.

**For a fully customized build** with your own name, icon and app ID, start
from the [Hassonic Household Template](https://github.com/JeffSteinbok/Hassonic-Household-Template#readme); its README lists what
you'll need. Then come back here at step 2.

> **Just looking?** Open the app and tap **Try the Demo** on the welcome
> screen. It shows a made-up home, works offline, and **Exit Demo** takes you
> back.

## 1. Install

Install **Hassonic** on an iPhone with iOS 26 or later. It's coming to the
App Store.

## 2. Connect to Home Assistant

1. Open Hassonic and tap **Get Started**.
2. Enter your Home Assistant's address, the one you use in a browser, such as
   `https://home.example.com` or your Home Assistant Cloud address.
3. Leave **Dashboard file** as `hassonic/dashboard.yaml` unless you keep it
   somewhere else (see step 3).
4. Tap **Log in with Home Assistant** and sign in on your Home Assistant's own
   page. Hassonic never sees your password; it keeps the tokens Home Assistant
   gives it in the iOS Keychain and renews them itself.

Under **Advanced Connection Settings**:

| Setting | What it's for |
|---|---|
| **Internal URL** | Your Home Assistant's address on your home network, such as `http://homeassistant.local:8123`. Hassonic uses it whenever it answers, and the main address otherwise. |
| **Sign-in client ID** | The page Home Assistant checks when you log in. Leave it alone unless you [host your own](sign-in-page.md). |

## 3. Give it a dashboard {#dashboard}

Hassonic shows what one YAML file on your Home Assistant says: the pages,
cards, rooms and speakers. It lives in one folder, `hassonic`, inside Home
Assistant's `www` folder, beside your room pictures and TV app logos:

```
/config/www/hassonic/
├── dashboard.yaml
├── rooms/
└── apps/
```

Already have a `hassonic` folder, say from the
[household template](https://github.com/JeffSteinbok/Hassonic-Household-Template#readme)?
**Copy it into `/config/www/`** and skip to step 5. Otherwise, until the
file exists, the app shows **No dashboard found** with these steps.

1. **Make a starter.** Tap **Make a Starter Dashboard**. Hassonic writes one
   from your Home Assistant: thermostats, lights and covers on a Home page,
   alarms on a Security page, a People page, and a Spotify account with your
   speakers. **Copy** it, or **Share** it as a file to Files, AirDrop or a Mac.
   It's also in Settings → Dashboard Configuration.
2. **Open your Home Assistant config folder** with the **File editor** or
   **Studio Code Server** add-on, the **Samba share** add-on, or SSH. It's the
   folder with `configuration.yaml` in it, `/config`.
3. **Make a `www` folder** next to `configuration.yaml` if there isn't one,
   then **restart Home Assistant** (Settings → System → Restart). It only
   serves a `www` folder that existed when it started.
4. **Save the file** as `www/hassonic/dashboard.yaml`, or wherever
   **Dashboard file** says.
5. **Check it's served:** `https://<your-home-assistant>/local/hassonic/dashboard.yaml`
   should show the YAML in a browser.
6. In Hassonic, tap **Check Again**, or pull down on any page.

Room pictures go in `www/hassonic/rooms/` and are written
`/local/hassonic/rooms/<file>` in the dashboard; TV app logos go in
`www/hassonic/apps/`, written `/local/hassonic/apps/<file>`.

From then on, edit the file and pull down in the app. If a change has a
mistake, Hassonic keeps the last good version and names the line that's wrong.

> **Files in `www` are public.** Home Assistant serves them at `/local/`
> without a login, to anyone who can reach it. The dashboard holds entity IDs
> and names, not passwords, but don't put anything in it you wouldn't want
> seen. The same goes for room pictures.

The [dashboard reference](https://github.com/JeffSteinbok/Hassonic-iOS/blob/main/docs/dashboard/README.md) covers every card and option.

## Troubleshooting

| What you see | What to do |
|---|---|
| **No dashboard found**, but the file is there | Check the name matches **Dashboard file** exactly, and that the browser check in step 5 works. If `www` is new, restart Home Assistant. |
| "Home Assistant returned a web page instead of the dashboard YAML" | Home Assistant is starting up, or `www` was created after it started. Restart it. |
| "Dashboard config was not updated: …" | The message names the problem and the key. Fix the file and pull down. |
| Login page says the redirect isn't allowed | The sign-in client ID page doesn't list the app's return address. Use the default, or see [hosting your own](sign-in-page.md). |
| Can't reach your home | Check the address works in Safari on the phone. Away from home you need an address that works outside, such as Home Assistant Cloud. |

Still stuck? See [Support](support.md).
