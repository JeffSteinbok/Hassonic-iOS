# Structure: the file, pages, sections and rooms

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
| `media` | map | no | Music accounts, speakers and groups. See [Music](features/media.md). Omit it if you don't use the Music tab. |
| `speakerClaim` | map | no | Switching a shared speaker to an account. See [Speaker claim](features/speaker-claim.md). |
| `assistant` | map | no | See [Assistant](features/assistant.md). |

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
| `type` | string | yes | | One of the [card types](README.md#cards). |
| `title` | string | no | the entity's friendly name, or none | A name for the card. |
| `entity` | entity ID | for most | | The Home Assistant entity the card controls, such as `light.kitchen`. Each card type takes one domain, and the file is rejected if an entity is in the wrong one: `Card 'light' requires a light.* entity, not 'switch.kitchen'.` |

An unknown `type` (a typo, or a card from a newer version of the app) shows a
placeholder saying so, and the rest of the dashboard still loads. The
validator warns about it.

The file is data only: what each card does and which Home Assistant services
it calls are built into the app.

The card types are listed in the [index](README.md#cards), one page each.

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
            image: /local/hassonic/rooms/kitchen.png
            hotspots:
              - { entity: light.kitchen_pendants, x: 0.42, y: 0.12 }
```

A room page can hold other cards too, such as a [`tv_remote`](cards/tv_remote.md)
under the picture.

<!-- nav -->
---

← [Setup](setup.md) · [Back to index](README.md) · [Defaults](defaults.md) →
