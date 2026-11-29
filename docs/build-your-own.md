---
title: Build your own
description: Fork Hassonic, give it your own name and app ID, and run it on your iPhone or ship it to TestFlight.
---

# Build your own

Hassonic is MIT licensed. You can build it for yourself, or make your own
app from it, for one household or for anyone. You'll need a Mac with Xcode 26
or later, [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`), and an Apple Developer Program membership to run
it on a device.

## 1. Fork and build

```bash
git clone https://github.com/<you>/Hassonic-iOS.git
cd Hassonic-iOS
xcodegen generate          # makes Hassonic.xcodeproj from project.yml
open Hassonic.xcodeproj
```

It runs in the simulator straight away as `com.example.Hassonic`.

## 2. Make it yours: `Config/Local.xcconfig`

Copy `Config/Local.xcconfig.example` to `Config/Local.xcconfig` (it's
gitignored) and set:

| Setting | What to put |
|---|---|
| `BUNDLE_ID_PREFIX` | Your reverse-domain prefix, e.g. `com.yourname`. The app becomes `com.yourname.Hassonic`, and its widgets `….Widgets`. |
| `DEVELOPMENT_TEAM` | Your team ID, from Xcode → Settings → Accounts. |
| `APP_NAME` | The name under the icon. Default **Hassonic**. |
| `CONFIG_NAME` | The default dashboard file, `<name>.yaml`. The connect screen can still change it per server. |
| `APP_URL_SCHEME` | The app's link scheme, default `hassonic`. Give your build its own (e.g. `myhome`) if it may share a phone with Hassonic, or iOS sends `hassonic://` links to either one. Your sign-in page must then list `<scheme>://auth-callback`. |
| `HA_OAUTH_CLIENT_ID` | The default [sign-in page](sign-in-page.md). Default: this site. |
| `PUSH_ENABLED` | `NO` leaves out push notifications entirely. `YES` (the default for a fork) needs your own Firebase project and relay; see [push notification setup](push-notification-setup.md). |
| `APP_BUNDLE_ID` | Only to keep an app you already have in App Store Connect. |

Run `xcodegen generate` again, pick your iPhone in Xcode and press Run.
Debug builds install beside it as **<name> Dev**, with a DEV badge, reading
`<name>-dev.yaml`.

The **Hassonic Public** scheme builds the public Hassonic app from
`Config/Public.xcconfig` instead; you won't need it for your own.

## 3. Ship it (optional)

To put your build on TestFlight:

1. Create the app in [App Store Connect](https://appstoreconnect.apple.com)
   with your bundle ID.
2. Make an App Store Connect API key (Users and Access → Integrations) and
   save the `.p8` file.
3. Run `scripts/testflight.sh` with the key in `ASC_KEY_PATH` (the `.p8`),
   `ASC_KEY_ID` and `ASC_ISSUER_ID`. It
   archives a Release build with your `Local.xcconfig`, stamps the build
   number and uploads it.

If you publish it for others, please give it your own name and icon so
nobody confuses it with Hassonic, keep the MIT notice, and don't use the Home
Assistant name or logo in a way that suggests it's official.

## Keeping up

Your settings live in `Local.xcconfig`, outside the code, so pulling new
versions of Hassonic doesn't conflict with them.
