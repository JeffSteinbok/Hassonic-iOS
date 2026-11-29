# Dashboard reference

## For agents

These docs are written mainly for AI agents to read and act on: exact
fields, types, defaults and examples. People will find the friendlier
version on the [Hassonic website](https://jeffsteinbok.github.io/Hassonic-iOS/).

Hassonic shows what one YAML file on your Home Assistant says: the pages, the
cards on them, the rooms, and the speakers. This is the reference for that
file. The [setup guide](https://jeffsteinbok.github.io/Hassonic-iOS/setup.html#dashboard)
covers putting it on Home Assistant the first time.

- [Where the file lives](#where-the-file-lives)
- [The file at a glance](#the-file-at-a-glance)
- [Pages](#pages)
- [Sections](#sections)
- [Cards](#cards) and the [card types](#card-types)
- [Rooms](#rooms)
- [Music: `media` and `speakerClaim`](media.md)
- [The Assistant microphone: `assistant`](#assistant)
- [Editing, checking and deploying](editing.md), with [troubleshooting](editing.md#troubleshooting)

## Where the file lives

The app reads `hassonic.yaml` (or whatever the connect screen's **Dashboard
file** says) from Home Assistant's `www` folder, the one next to
`configuration.yaml`, which Home Assistant serves at `/local/` without a
login. Debug builds read `<name>-dev.yaml`.

- **No file yet?** After you sign in, the app shows **No dashboard found**,
  and **Make a Starter Dashboard** writes one from your own devices (lights,
  thermostats, covers, alarms, people, and a Spotify account with your
  speakers) to copy or share. It's also under Settings → Dashboard
  Configuration.
- **Restart Home Assistant after creating `www`.** It only serves `/local/`
  for a folder that existed when it started; skipping this is the usual reason
  for "a web page instead of the dashboard YAML".
- **Check it's served:** `https://<your-home-assistant>/local/hassonic.yaml`
  should show the YAML in a browser, not a login or error page.
- **Edit, then pull down** on any page. The app also reloads on launch and
  when it comes back to the foreground.

The app keeps the last file that fetched and validated. If a new one is
invalid or the server returns an error, it keeps the last good one and shows a
warning naming the problem. A network failure keeps it without a warning.
Until the first good fetch it uses the example bundled with the app, and if
Home Assistant says there's no such file, it shows No dashboard found instead.

> **Files in `www` are public** to anyone who can reach your Home Assistant.
> The dashboard holds entity IDs and names, no secrets, but don't put anything
> in it you wouldn't want seen. The same goes for room pictures.

## The file at a glance

```yaml
version: 1                 # required, always 1

pages:                     # required: the tabs, rooms and their cards
  - id: home
    title: Home
    system_icon: house.fill
    sections:
      - title: Downstairs
        cards:
          - type: light
            entity: light.family_room_lights
          - type: cover
            entity: cover.awning
            title: Awning

  - id: security
    title: Security
    system_icon: shield.fill
    sections:
      - cards:
          - type: alarm
            entity: alarm_control_panel.home
          - type: llm_vision_timeline
            title: Security History

media:                     # optional: music accounts, speakers, favorites
  accounts: [...]

speakerClaim: {...}        # optional: only when several accounts share speakers
assistant: {...}           # optional: the Assistant microphone
```

| Key | Type | Required | What it is |
|---|---|---|---|
| `version` | int | yes | Always `1`. |
| `pages` | list of pages | yes | At least one, and at least one that isn't a room. See [Pages](#pages). |
| `media` | map | no | Music accounts, speakers and groups. See [Music](media.md). Omit it if you don't use the Music tab. |
| `speakerClaim` | map | no | Switching a shared speaker to an account. See [Music](media.md#speakerclaim). |
| `assistant` | map | no | See [Assistant](#assistant). |

Keys are case-sensitive. A key the app doesn't know is ignored rather than
rejected, by the app and by `scripts/validate_config.sh` alike, so a
misspelled optional key (`exclude_signed_in_user` for `excludeSignedInUser`)
does nothing. If a setting seems to have no effect, check its spelling.

## Pages

Each page is a tab (or, with `room: true`, a room). Order in the file is the
order on screen.

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `id` | string | yes | | Unique across the file. It names the page in links (`hassonic://<id>`), Shortcuts and the Lock Screen. Avoid `music`, `settings`, `connection`, `about` and `assistant`, which those links already use. |
| `title` | string | yes | | The tab's name. |
| `system_icon` | string (SF Symbol) | yes | | An [SF Symbols](https://developer.apple.com/sf-symbols/) name for the tab, such as `house.fill`. |
| `sections` | list of sections | yes | | The page's sections, in order. May be empty (`[]`). |
| `room` | bool | no | `false` | `true` makes the page a room: no tab, opened from the Rooms strip on the first page that isn't a room. See [Rooms](#rooms). |

## Sections

A section groups cards under an optional heading.

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `title` | string | no | none | A heading above the cards. |
| `cards` | list of cards | yes | | The cards, in order. See [Cards](#cards). |

## Cards

Every card has a `type`, which picks what it is and which other fields it
takes. These apply to all of them:

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | One of the [card types](#card-types) below. |
| `title` | string | no | the entity's friendly name, or none | A name for the card. |
| `entity` | entity ID | for most | | The Home Assistant entity the card controls, such as `light.kitchen`. Each card type takes one domain, and the file is rejected if an entity is in the wrong one: `Card 'light' requires a light.* entity, not 'switch.kitchen'.` |

An unknown `type` (a typo, or a card from a newer version of the app) shows a
placeholder saying so, and the rest of the dashboard still loads. The
validator warns about it.

The file is data only: what each card does and which Home Assistant services
it calls are built into the app.

### Card types

| Type | What it shows | Needs |
|---|---|---|
| [`light`](cards/light.md) | An on/off row for a light | `entity: light.*` |
| [`cover`](cards/cover.md) | Open, close, stop and position for a blind, awning or garage door | `entity: cover.*` |
| [`thermostat`](cards/thermostat.md) | Temperatures, setpoint and modes | `entity: climate.*` |
| [`alarm`](cards/alarm.md) | Alarm status, arm modes and a confirmed disarm | `entity: alarm_control_panel.*` |
| [`llm_vision_timeline`](cards/llm_vision_timeline.md) | What your cameras saw, from LLM Vision | the [LLM Vision](https://github.com/valentinfrlch/ha-llmvision) integration |
| [`people`](cards/people.md) | Where everyone is, on a map | `person.*` entities |
| [`room`](cards/room.md) | A picture of a room with a button on each device | `image`, `hotspots` |
| [`tv_remote`](cards/tv_remote.md) | A TV and cable box remote | `tv`, `box`, or both |

Each card needs only its own kind of entity or integration. `light`, `cover`,
`alarm` and `people` work with any entity in their domain, `thermostat` with
any `climate.*` (ecobee, Nest, generic thermostats, …), while
`llm_vision_timeline` and `tv_remote` need their own integrations. A card you
don't list never touches its integration, so none of them is a requirement of
the app.

## Rooms

A room is a page with `room: true` holding one [`room`](cards/room.md) card.
Rooms don't get a tab; they open from the Rooms strip on the first page that
isn't a room, so a file needs at least one page that isn't (`Every page is a
room` otherwise). Swipe left and right to move between rooms.

```yaml
  - id: kitchen
    title: Kitchen
    system_icon: refrigerator
    room: true
    sections:
      - cards:
          - type: room
            image: /local/rooms/kitchen.png
            hotspots:
              - { entity: light.kitchen_pendants, x: 0.42, y: 0.12 }
```

A room page can hold other cards too, such as a [`tv_remote`](cards/tv_remote.md)
under the picture.

## Assistant

An optional top-level `assistant` block puts a microphone beside the menu on
each page. It opens a hold-to-record sheet that sends a spoken directive and
shows its progress and result. Gateway credentials are paired on each device
and never belong in this file.

```yaml
assistant:
  session: main         # default main
  title: Assistant      # default Assistant
  system_icon: sparkles # default sparkles
```

The app always uses the `hassonic` agent; YAML can't change it, and a legacy
`agent` key is ignored. See [Assistant setup](../assistant.md) for pairing and
permissions.
