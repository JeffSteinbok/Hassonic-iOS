# `tv_remote`

A remote for a TV and a cable box, one panel per device, both on screen
together. TV: power, volume, mute, a round pad, Home, Back, play/pause and
number keys, and a page of app tiles. Box: page and channel rockers, a pad
with OK and A–D, Back, Exit, Guide, Info, its menu key, playback and number
keys, and for an Xfinity box, a voice key.

<img src="../images/tv_remote.png" width="300" alt="A TV remote card: the TV panel above the cable box panel">

## Fields

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | `tv_remote` |
| `title` | string | no | none | The card's name. |
| `tv` | device | one of `tv`, `box` | none | The TV; see [Device fields](#device-fields-tv-and-box). |
| `box` | device | one of `tv`, `box` | none | The cable box; see [Device fields](#device-fields-tv-and-box). A card with neither is rejected. |
| `box_sources` | list of strings | no | none | The TV's source names that mean it's showing the box, such as a renamed HDMI input called `Comcast`. See [Which panel is live](#which-panel-is-live). |
| `lockScreen` | list of strings | no | none | The keys the page's pinned Lock Screen activity shows. See [Lock Screen](#lock-screen). |

### Device fields (`tv` and `box`)

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `kind` | `samsung` or `xfinity` | yes | | `samsung`: the [SamsungTV Smart](https://github.com/ollo69/ha-samsungtv-smart) custom integration, or Home Assistant's built-in [Samsung Smart TV](https://www.home-assistant.io/integrations/samsungtv) (both take the same key codes). `xfinity`: the [xfinity_remote](https://github.com/JeffSteinbok/hass-xfinityremote) custom integration. It decides how each key is spelled in `remote.send_command`. |
| `remote` | entity ID, `remote.*` | yes | | That integration's remote entity. |
| `mediaPlayer` | entity ID, `media_player.*` | no | none | For Samsung, play/pause toggles through it; without one the key alternates pause and play. Required for `apps`. |
| `name` | string | no | "Samsung TV" or "Xfinity" | The panel's label. Naming the box also labels its menu key "Menu" instead of "Xfinity". |
| `power` | entity ID, `script.*` | no | the device's own power command | A script the power key runs instead. A Samsung's network remote can turn it off but not on, so point this at a script that sends the TV's IR power code through an IR blaster such as a Broadlink. |
| `apps` | list of apps | no, `tv` only | none | A page of app tiles; see [App tiles](#app-tiles). Needs `mediaPlayer`. |
| `favorites` | list of `{name, say, icon?}` | no, `xfinity` only | none | Saved voice commands, offered by the ★ key beside the voice key: `name` (string) for the menu, `say` (string) for what to say, optional `icon` (SF Symbol). |

## Example

```yaml
- type: tv_remote
  title: Family Room
  box_sources: [Comcast]             # TV source names for the cable box
  tv:
    kind: samsung
    remote: remote.family_room_samsung_tv
    mediaPlayer: media_player.family_room_samsung_tv
    apps:                            # a page of app tiles beside the box's keys
      - { name: Netflix, color: "#000000", image: /local/hassonic/apps/netflix.png }
      - { name: Xfinity, source: HDMI, script: script.tv_hdmi1, color: "#5B2BD9" } # the box's HDMI port
      - { name: Max, source: HBO Max, color: "#002BE7" }
  box:
    kind: xfinity
    remote: remote.xfinity
    favorites:                       # the ★ key's menu
      - { name: ESPN, say: "watch ESPN", icon: sportscourt.fill }
      - { name: Kids movies, say: "show me kids movies" }
```

## App tiles

<img src="../../images/remote-netflix.png" width="240" alt="The TV panel and its apps page, with Netflix on screen">

Each tile opens an app on the TV. With a `box`, the tiles are a second page
of the box's panel; see [Which panel is live](#which-panel-is-live).

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `name` | string | yes | | The tile's label. |
| `source` | string | no | `name` | The app exactly as the TV's `source_list` spells it, opened with `media_player.select_source`. A source that's an input (`HDMI`) switches the TV to it, e.g. to the box. |
| `color` | string `#RRGGBB` | no | none | The tile's brand colour, `#RRGGBB`. Anything else is rejected. |
| `image` | string (path or URL) | no | none | A logo at a Home Assistant path such as `/local/hassonic/apps/netflix.png` (a file in `/config/www/hassonic/apps/`). Without one the tile shows the name on the colour. |
| `script` | entity ID, `script.*` | no | none | A `script.*` the tile runs with `script.turn_on` instead, e.g. one that sends the TV's IR code for HDMI 1 through a Broadlink. |
| `key` | string | no | none | A key code sent with `remote.send_command` to the TV's `remote` instead, e.g. `KEY_HDMI2`. With SamsungTV Smart and SmartThings, `ST_HDMI2` selects the port through SmartThings. |
| `appId` | string | no | none | The TV's own ID for the app (a Tizen app ID on Samsung), opened with `media_player.play_media` and type `app`, for when the integration maps a `source` name to the wrong app. |

A `script` wins over `appId`, `appId` over `key`, and `key` over `source`, so
a tile can keep `source` for app builds that predate them.

Samsung's generic `HDMI` source steps to the next input each time rather than
picking one, so to pick a port use a `script` or a `key`. Some Samsungs (a
2018 model, for one) ignore the network HDMI keys, and IR is what works there.

The app on screen gets a ring. Tapping one while the TV is off turns it on
first (with `power` if set), waits for it, then opens the app. Each tile is
also a Siri and Shortcuts action: "Open Netflix on the Family Room TV with
Hassonic".

## From a real setup

From the [full household example](https://github.com/JeffSteinbok/Hassonic-Household-Template/blob/main/examples/full-household/dashboard.yaml), a real dashboard, anonymized:

```yaml
# One panel per device, both always on screen.
- type: tv_remote
  title: Family Room
  box_sources: [Comcast]
  tv:
    kind: samsung
    remote: remote.family_room_samsung_tv
    mediaPlayer: media_player.family_room_samsung_tv
    # IR power toggle through the Broadlink: the network remote can't wake the TV.
    power: script.family_room_samsung_tv_power_toggle
    # The apps page beside the Xfinity keys. source is the app's name in the
    # TV's source_list. The logos aren't included (they're the services'
    # trademarks): supply your own PNGs in hassonic/apps/, deployed to
    # /config/www/hassonic/apps/, or drop image: and the tile shows the name.
    # Xfinity is the cable box, on HDMI 1. The TV's generic HDMI source steps
    # to the next input each press, and this 2018 Samsung ignores the network
    # keys KEY_HDMI1/KEY_HDMI2, but its IR codes through the Broadlink work.
    # So the tile runs script.family_room_samsung_tv_hdmi1 (sends the HDMI 1
    # IR code via remote.family_room_universal_remote), after waking the TV
    # if it's off. source: HDMI stays only for app builds older than script
    # support, which ignore script. For the Xfinity Stream app instead, drop
    # script and use source: Xfinity Stream.
    apps:
    - { name: Netflix, color: "#000000", image: /local/hassonic/apps/netflix.png }
    - { name: Xfinity, source: HDMI, script: script.family_room_samsung_tv_hdmi1, color: "#6135F6", image: /local/hassonic/apps/xfinity.png }
    - { name: Prime Video, color: "#0779FF", image: /local/hassonic/apps/primevideo.png }
    # HBO Max launches only by the new app's ID (3202301029760). The old 2016
    # app (3201601007230) ignored every remote launch, and select_source
    # "HBO Max" may hit the old one, so the tile uses appId.
    - { name: HBO Max, appId: "3202301029760", color: "#002BE7", image: /local/hassonic/apps/hbomax.png }
    - { name: Hulu, color: "#1CE783", image: /local/hassonic/apps/hulu.png }
    - { name: Plex, source: "Plex - Free Movies ＆ TV", color: "#1F1F1F", image: /local/hassonic/apps/plex.png }
    - { name: Apple TV, source: Apple TV, color: "#000000", image: /local/hassonic/apps/appletv.png }
    - { name: Disney+, source: Disney+, color: "#0E1A6C", image: /local/hassonic/apps/disneyplus.png }
  box:
    kind: xfinity
    remote: remote.xfinity
    favorites:
    - { name: Ball game, say: watch the baseball game, icon: baseball.fill }
    - { name: Football game, say: watch the football game, icon: football.fill }
    - { name: Baseball, say: show me baseball, icon: baseball }
    - { name: Football, say: show me football, icon: football }
  # On the Lock Screen when the page is pinned.
  lockScreen: [tv.playPause, box.playPause]
```

## Which panel is live

At the card level, optional `box_sources` lists the TV's source labels that show
the box (for example a renamed HDMI input called `Comcast`). Matching ignores
case and surrounding whitespace. These labels always take precedence over app
detection. Without it, standard inputs and unknown or renamed sources still
keep the box controls usable. A source appearing in `source_list` alone is not
proof that it is an app.

With `apps` and a `box`, the box's panel has two pages: its keys, and the
apps. Swipe across the panel to switch, or tap its dots; swiping anywhere else
on a room page still changes rooms. It opens on the apps, unless the TV is on
the box (one of `box_sources`, or any input), when it opens on the keys, and it
follows the TV when it switches to or away from the box.

The box panel is disabled only when the TV is known to be off, showing a
recognized built-in app, or Home Assistant is disconnected. A caption beside the page dots
explains why (for example, "TV is showing Netflix"). Uncertain TV state never
disables an otherwise connected remote.

## Panels

Each device gets its own panel and its keys always go to that device: the `tv`
panel is drawn like the Samsung remote, the `box` panel like the X1. Either can
be left out. The 123 key opens a number pad for that device whose digits send as
you tap them, with Last (previous channel) and Enter.

## Voice

An `xfinity` box panel has a voice key. Tap it and say what you'd say into the
box's own voice remote ("watch ESPN", "show me comedies"); the words go to the
box through the integration's `xfinity_remote.send_text` once you stop talking.
With `favorites`, a ★ key beside it opens a menu of them.

## Lock Screen

`lockScreen` picks the keys the page's pinned Lock Screen activity shows, in
order: `open` for the page, `tv.` or `box.` and a key (`tv.power`,
`box.playPause`), or `app.` and the name of one of the TV's apps
(`app.Netflix`).

```yaml
  lockScreen: [open, tv.power, box.playPause, app.Netflix]
```

The keys are `power`, `volumeUp`, `volumeDown`, `mute`, `up`, `down`,
`left`, `right`, `ok`, `back`, `home`, `exit`, `info`, `guide`, `menu`,
`pageUp`, `pageDown`, `channelUp`, `channelDown`, `rewind`, `playPause`,
`fastForward`, `record`, `keyA`, `keyB`, `keyC`, `keyD`, `lastChannel` and
`enter`. Anything else is rejected by name.

<!-- nav -->
---

← [`room`](room.md) · [Back to index](../README.md) · [Music](../features/media.md) →
