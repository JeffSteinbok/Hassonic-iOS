<p align="center">
  <img src="docs/images/logo.png" width="128" height="128" alt="Hassonic logo">
</p>

<h1 align="center">Hassonic</h1>

<p align="center">
  A native iPhone app for <a href="https://www.home-assistant.io/">Home Assistant</a>:<br>
  your music, your rooms and your household, laid out in one YAML file.
</p>

<p align="center">
  <a href="https://github.com/JeffSteinbok/Hassonic-iOS/actions/workflows/build.yml"><img src="https://github.com/JeffSteinbok/Hassonic-iOS/actions/workflows/build.yml/badge.svg" alt="Build and test"></a>
  <a href="https://github.com/JeffSteinbok/Hassonic-iOS/actions/workflows/validate-config.yml"><img src="https://github.com/JeffSteinbok/Hassonic-iOS/actions/workflows/validate-config.yml/badge.svg" alt="Validate config files"></a>
  <img src="https://img.shields.io/badge/iOS-26%2B-black?logo=apple" alt="iOS 26+">
  <img src="https://img.shields.io/badge/Swift-5-F05138?logo=swift&logoColor=white" alt="Swift 5">
  <a href="https://www.home-assistant.io/"><img src="https://img.shields.io/badge/Home%20Assistant-WebSocket%20API-18BCF2?logo=homeassistant&logoColor=white" alt="Home Assistant"></a>
  <a href="https://jeffsteinbok.github.io/Hassonic-iOS/"><img src="https://img.shields.io/badge/Website-jeffsteinbok.github.io-blue?logo=github-pages" alt="Website"></a>
</p>

<p align="center">
  <img src="docs/images/music.png" width="200" alt="Music">
  <img src="docs/images/room.png" width="200" alt="A room">
  <img src="docs/images/people.png" width="200" alt="People">
  <img src="docs/images/remote.png" width="200" alt="Remote">
</p>

> **Two ways to use it.** Install the public **Hassonic** app (coming to the
> App Store) and point it at your Home Assistant: no Mac or Xcode needed. Or
> make a fully customized build of your own, with your own name, icon and
> app ID, from the [household template](https://github.com/JeffSteinbok/Hassonic-Household-Template).
> The screenshots here come from the app's made-up demo household.

---

## Contents

- [What it does](#what-it-does)
- [What you need](#what-you-need)
- [Getting started](#getting-started): install, sign in, add your dashboard
- [Configuration](#configuration)
- [Development](#development): build from source, tests, screenshots, scripts
- [How it's built](#how-its-built)
- [Limitations](#limitations)

---

## What it does

<table>
<tr><td width="230"><img src="docs/images/music.png" width="220" alt="Music"></td><td>
<b>Music.</b> Two layouts. With nothing playing, the tab is for starting
something: pick a speaker, <b>Resume</b> the last thing played, or tap a cover
in <b>Recents</b> or <b>Favorites</b>, shown whole, never cropped, or
<b>Browse</b> the library. Once music plays, a square <b>Now Playing</b> card
leads, with the speaker's volume, one row to play something else, and every
speaker's volume below. All of it for each streaming account in the house;
pick which speaker or group plays, and a group's volume moves all its speakers
together. When music starts, any speaker the handoff turned down is put back
where it was. A <b>Live Activity</b> on the Lock Screen and in the Dynamic
Island lets you switch speakers and change the volume without opening the app.
</td></tr>
<tr><td><img src="docs/images/home.png" width="220" alt="Home"></td><td>
<b>Pages you lay out.</b> Each tab is a page from your dashboard file: lights,
covers, thermostats, an alarm panel, TV remotes, people. Rooms show as tiles
at the top of the first page. Every page is also a Siri and Shortcuts action.
</td></tr>
<tr><td><img src="docs/images/room.png" width="220" alt="A room"></td><td>
<b>Rooms.</b> A picture of the room with a button on each device, where it
really is. Tap to toggle a light, fan or speaker; hold for brightness, speed
or volume. Lights that are on glow on the floor. An oven or fridge shows its
temperature on the picture, and a tap opens its modes and setpoint. Chips
above show the room's sensors; buttons below set several devices at once.
Swipe left or right for the next room, with page dots to show where you are.
</td></tr>
<tr><td><img src="docs/images/remote.png" width="220" alt="Remote"></td><td>
<b>TV remote.</b> A TV and the box plugged into it, each with its own panel.
Beside the box's keys is a page of the TV's apps as brand-coloured tiles: tap
one and the TV turns on if it needs to and opens it. Keys grey out while the
TV is off, and the box's panel dims while the TV is showing one of its own
apps. An Xfinity box takes spoken commands too.
</td></tr>
<tr><td><img src="docs/images/people.png" width="220" alt="People"></td><td>
<b>People.</b> Everyone in the household on one map, with where they are, how
far from home and since when.
</td></tr>
<tr><td><img src="docs/images/history.png" width="220" alt="A person's history"></td><td>
<b>History.</b> Tap someone to see their day: the path they took on a map, and
each place they stayed and for how long. Go back as many days as Home
Assistant keeps.
</td></tr>
<tr><td><img src="docs/images/security.png" width="220" alt="Security"></td><td>
<b>Security.</b> Arm and disarm your alarm. With LLM Vision, what your cameras
saw reads like a person's history: a row of days, then that day's events; tap
one for its picture and swipe to the next.
</td></tr>
</table>

Everything comes from **one YAML file on your Home Assistant**. Change it, pull
down in the app, and it updates. A mistake in the file doesn't break the app:
it keeps the last good version and tells you which key is wrong.

No Home Assistant? Tap **Try the Demo** on the welcome screen for a made-up
home that works offline.

---

## What you need

**To use the app as it is** (the public Hassonic app):

- **An iPhone on iOS 26 or later.**
- **A Home Assistant your phone can reach.** An external URL (Home Assistant
  Cloud or your own) works anywhere; an optional internal URL is used whenever
  it answers, such as on your home Wi-Fi.
- **A `hassonic` folder** in `/config/www` on Home Assistant, holding your
  dashboard file and pictures. The app writes a starter dashboard from your own devices, so you don't have to start from scratch.

That's all: no Mac, Xcode or developer account.

**To make a fully customized build** (your own name, icon, app ID and
household features), start from the
[Hassonic Household Template](https://github.com/JeffSteinbok/Hassonic-Household-Template); its README lists what you'll need.

Each card only needs its own integration, and a card you don't use needs
nothing:

| Card | Needs |
|---|---|
| Music, Live Activity | A music service whose account entity lists speakers in `source_list` (Spotify Connect is the one tested), and speakers as `media_player` entities (Echo, Sonos, Google, receivers…). Playback uses stock `media_player` services. |
| Moving a speaker between accounts | **Alexa Media Player** (HACS) and Echo devices. Optional; see [Spotify and Alexa](docs/SPOTIFY_AND_ALEXA.md). |
| `light`, `cover`, `alarm`, `thermostat`, `people`, `room` | Entities of those kinds. Rooms take lights, fans, switches, speakers, covers, ovens and fridges (`water_heater`), and sensors. |
| `tv_remote` | **SamsungTV Smart** (HACS) or HA's built-in **Samsung Smart TV**, and for a cable box the [**Xfinity Remote**](https://github.com/JeffSteinbok/hass-xfinityremote) integration. |
| `llm_vision_timeline` | **LLM Vision** (HACS) and an AI provider for it. |

---

## Getting started

### 1. Install

Install **Hassonic** on your iPhone. It's coming to the App Store. For a build
of your own instead, follow the [household template](https://github.com/JeffSteinbok/Hassonic-Household-Template) and come back here
at step 2.

### 2. Sign in

Open the app, tap **Get Started**, enter your Home Assistant URL and tap
**Log in with Home Assistant**. **Dashboard file** is the file the app reads
under `/local/` (step 3), `hassonic/dashboard.yaml`, and each server keeps
its own. You sign in on your own server's page; the app
keeps the tokens in the iOS Keychain and renews them itself.

During sign-in, Home Assistant checks a small public page that names the
app's return address, `hassonic://auth-callback`. That page is
[`docs/index.html`](docs/index.html), served at
[jeffsteinbok.github.io/Hassonic-iOS](https://jeffsteinbok.github.io/Hassonic-iOS/).
It holds no data. If you'd rather not depend on it, publish your own copy
and enter its address under **Advanced Connection Settings → Sign-in client
ID** (saved with the server; log in again after changing it). [Hosting your own
sign-in page](https://jeffsteinbok.github.io/Hassonic-iOS/sign-in-page.html)
explains the tag. The site is `docs/` on main (GitHub Pages), and the
**Website** check fails any change that drops the tag from its front page.

### 3. Add your dashboard

The app shows nothing of yours until it has a dashboard file:

1. Open your Home Assistant config folder: the **File editor** or **Studio
   Code Server** add-on, the **Samba share** add-on, or SSH.
2. Copy the `hassonic` folder (your `dashboard.yaml`, `rooms/` and `apps/`)
   into `www`, making `www` next to `configuration.yaml` if there isn't one,
   and **restart Home Assistant** if you just made it. It only serves folders
   that existed when it started.
3. No dashboard yet? Make `www/hassonic/dashboard.yaml`. The
   app's **No dashboard found** screen makes a starter from your own
   devices (**Make a Starter Dashboard**, to copy or share). Or start from
   the [example in the dashboard reference](docs/dashboard/structure.md), with
   your own entity IDs (Settings → Devices & services → Entities).
4. Check that `https://<your-home-assistant>/local/hassonic/dashboard.yaml` opens in a
   browser, then pull down on any page in the app.

The [setup guide](https://jeffsteinbok.github.io/Hassonic-iOS/setup.html) on
the website walks through the same steps.

---

## Configuration

[**The dashboard reference**](docs/dashboard/README.md) covers every
[card type](docs/dashboard/README.md#cards) and option, one page per card. A small example:

```yaml
version: 1
pages:
  - id: home
    title: Home
    system_icon: house.fill
    sections:
      - title: Downstairs
        cards:
          - type: light
            entity: light.porch_lights
          - type: thermostat
            entity: climate.thermostat

  - id: living_room          # a room: a tile on the first page
    title: Living Room
    system_icon: sofa.fill
    room: true
    sections:
      - cards:
          - type: room
            image: /local/hassonic/rooms/living_room.png   # www/hassonic/rooms/
            hotspots:
              - { entity: light.floor_lamp, icon: torchiere, x: 0.09, y: 0.10 }
              - { entity: media_player.living_room_tv, icon: tv.fill, x: 0.50, y: 0.07 }
```

Hotspot `x` and `y` are where the device sits in the picture, as a fraction
of its width and height.

To check a file before Home Assistant serves it:

```bash
scripts/validate_config.sh dashboard.yaml
```

The optional Assistant adds a microphone beside the menu on every page: tap to
speak a directive, then follow its progress and result. It sends when you finish speaking.

More: [Spotify and Alexa](docs/SPOTIFY_AND_ALEXA.md) ·
[Assistant and device pairing](docs/assistant.md) ·
[Jev safety skill](docs/assistant-safety.md) ·
[Live Activity](docs/live-activity.md) ·
[Push notifications](docs/push-notification-setup.md)

---

## Development

### Build from source

```bash
git clone https://github.com/JeffSteinbok/Hassonic-iOS.git
cd Hassonic-iOS
xcodegen generate          # makes Hassonic.xcodeproj from project.yml
open Hassonic.xcodeproj
```

You'll need Xcode 26 or later and [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`). It runs in a simulator straight away as
`com.example.Hassonic`. To sign it for your iPhone, copy
`Config/Local.xcconfig.example` to `Config/Local.xcconfig` (gitignored) and
set at least `BUNDLE_ID_PREFIX` and `DEVELOPMENT_TEAM`; the
[household template](https://github.com/JeffSteinbok/Hassonic-Household-Template) explains every setting and keeps them in a repo of
their own. Debug builds install beside it as **Hassonic Dev**, with a DEV
badge. The **Hassonic Public** scheme builds the public app from
[`Config/Public.xcconfig`](Config/Public.xcconfig), whatever
`Local.xcconfig` says.

### Tests

```bash
xcodegen generate
xcodebuild test -project Hassonic.xcodeproj -scheme Hassonic \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:HassonicTests
```

The tests need no Home Assistant: `MockHAClient` stands in for the
connection, and JSON fixtures in `HassonicTests/Fixtures/` stand in for its
messages. Every pull request builds the app and runs them; `main` only
accepts a pull request once they pass.

### Screenshots

```bash
scripts/screenshots.py
```

Builds the app, loads the made-up household in [`Demo/Household`](Demo/Household)
into a simulator, and captures each screen into `docs/images/`, so no real
home ever ends up in a screenshot.

### Demo mode

**Try the Demo** on the welcome screen shows the same made-up household in
any build, Release included, for App Review and anyone without Home
Assistant. Nothing goes over the network: the app bundles `Demo/Household`
(dashboard, entities, history, camera events, music library and artwork),
moves its timestamps to now, and answers service calls in memory, so lights
switch, covers move, the thermostat and alarm change and music plays. A
banner across the top says it's a demo, with **Exit Demo**. It has no
third-party logos. After changing the household in `scripts/screenshots.py`,
run `scripts/demo_household.py` to rewrite the bundled files; CI checks
they're current.

### Scripts

| Script | What it does |
|---|---|
| `scripts/validate_config.sh <file>` | Checks a config with the app's own parser. |
| `scripts/deploy_config.py <file>` | Validates a config and copies it to Home Assistant (`--via ssh` or `--via copy`), then checks it's served. Needs `HA_URL` in `.ha.env`. |
| `scripts/inject_config.py <file>` | Loads a config into the app in a booted simulator, without Home Assistant. |
| `scripts/export_ha_entities.py` | Writes a sanitized list of your Home Assistant's entities to `docs/home-assistant-entities.json` (gitignored), handy when writing a config. |
| `scripts/ha_music_flow.py` | Runs the app's speaker-switching flow against your Home Assistant from the command line. |
| `scripts/add_app_icon.py` | Adds an alternate app icon to the in-app picker. |
| `scripts/screenshots.py` | Retakes the README screenshots. |
| `scripts/demo_household.py` | Rewrites the demo household the app bundles (`--check` to compare). |
| `scripts/check_site.py` | Checks the website: the sign-in tag on its front page, and every link on the site and in `docs/dashboard` (CI runs it). |
| `scripts/testflight.sh` | Archives a Release build and uploads it to TestFlight with your `Local.xcconfig`; `--public` for the public Hassonic app, `--no-upload` to stop at an `.ipa`. |
| `scripts/asc_public_app.py` | Registers the public app's bundle IDs and App Store profiles through the App Store Connect API. |

---

## How it's built

```
HassonicApp                  entry point: welcome, splash, tabs, or connection failed
├── HAWebSocketClient        the connection and every entity's state; service calls
├── AppConfigurationLoader   fetches and checks your YAML; keeps the last good one
├── AppRouter                tabs, rooms, links (hassonic://<page>), sheets
├── MusicZonesView           the Music tab
├── DashboardPageView        a page from the config, and its cards
├── RoomPlanCardView         a room: picture, hotspots, device controls
├── PeopleCardView           the People card, and each person's history
└── ZonesLiveActivityController   the Live Activity

HassonicWidgets              the Live Activity's Lock Screen and Dynamic Island views
Shared/                      what the app and the widget both compile
```

The Xcode project is generated from `project.yml` with XcodeGen and isn't
committed. Libraries: [Yams](https://github.com/jpsim/Yams) for YAML, and
[Firebase](https://github.com/firebase/firebase-ios-sdk) for push
notifications, which stay off until you add your own
`GoogleService-Info.plist`.

---

## Limitations

- One Home Assistant server at a time.
- The config is edited on the server, not in the app.
- The Live Activity updates while the app is running; see
  [Live Activity](docs/live-activity.md) for push-based options.

---

## Contributing

Issues and focused pull requests are welcome. Build and run the tests before
opening one, and never commit tokens, server addresses or anything else from
your own home.
