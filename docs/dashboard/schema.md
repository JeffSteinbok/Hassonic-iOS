# Schema: every key in one place

Every key the app reads, with its type and default. `?` marks an optional
key; anything without it is required where its parent is present. Keys are
case-sensitive, and keys not listed here are ignored. The app's own parser,
`Hassonic/AppConfiguration.swift` and `Hassonic/DashboardConfiguration.swift`,
is the source of truth, and `scripts/validate_config.sh` runs it.

```yaml
version: 1                                  # int, must be 1
pages:                                      # list, at least one page that isn't a room
  - id: string                              # unique
    title: string
    system_icon: string                     # SF Symbol
    room?: bool                             # default false
    sections:
      - title?: string
        cards:                              # each one of the card types below
          - type: string
            # ...the card's own fields

media?:
  provider?:
    name: string
    urlScheme?: string
    logoAsset?: string
  startVolume?:
    restore?: bool                          # default true
    floor?: number                          # 0–1, default 0.2
  accounts?:
    - id: string                            # unique
      displayName: string
      entityId: media_player.*
      favorites?:
        - { displayName: string, icon: string, contentType: string, contentId: string }
      speakers?:
        - entityId: media_player.*
          displayName: string
          icon: string
          sourceName?: string
          isEnabled?: bool                  # default true
          defaultVolume?: number            # 0–1
          proxy?: { entityId: media_player.*, inputSource: string }
      groups?:
        - entityId: media_player.*
          displayName: string
          icon: string
          sourceName?: string
          isEnabled?: bool                  # default true
          memberEntityIds?: [media_player.*]
      liveActivityZones?: [media_player.*]  # at most 4, castable, no repeats

speakerClaim?:
  deviceEntityIds: [media_player.*]
  command: { contentType: string, phrase: string }
  confirmation: { timestampAttribute: string, responseAttribute: string, matches: string }
  playback: { phrase: string, fallbackContent: string }
  timings?: { replyTimeoutSeconds?: 16, pollIntervalMs?: 500, commandCooldownMs?: 1500,
              settleSeconds?: 3, attemptsPerDevice?: 2 }

assistant?:
  session?: string                          # default main
  title?: string                            # default Assistant
  system_icon?: string                      # default sparkles
```

## Cards

```yaml
- type: light
  entity: light.*
  title?: string
  icon?: string                             # SF Symbol, or torchiere

- type: cover
  entity: cover.*
  title?: string

- type: thermostat
  entity: climate.*
  title?: string
  outside?: weather.* | sensor.*
  compact?: bool                            # default false

- type: alarm
  entity: alarm_control_panel.*
  title?: string

- type: llm_vision_timeline
  title?: string

- type: people
  title?: string
  entities?: [person.*]                     # default every person.*, by name
  excludeSignedInUser?: bool                # default true

- type: room
  title?: string
  image: string                             # /local/... or a URL
  hotspots:
    - { entity: any, x: 0–1, y: 0–1, label?: string, icon?: string, size?: regular | large }
  status?:
    - { entity: any, label?: string }
  actions?:
    - { name: string, icon?: string, on?: [entity], off?: [entity], script?: script.* }

- type: tv_remote                           # tv, box, or both
  title?: string
  box_sources?: [string]
  lockScreen?: [string]                     # open | tv.<key> | box.<key> | app.<name>
  tv?:
    kind: samsung | xfinity
    remote: remote.*
    mediaPlayer?: media_player.*
    name?: string
    power?: script.*
    apps?:                                  # needs mediaPlayer
      - { name: string, source?: string, color?: "#RRGGBB", image?: string,
          script?: script.*, key?: string, appId?: string }
  box?:
    kind: samsung | xfinity
    remote: remote.*
    mediaPlayer?: media_player.*
    name?: string
    power?: script.*
    favorites?:                             # xfinity only
      - { name: string, say: string, icon?: string }
```

<!-- nav -->
---

← [Troubleshooting](troubleshooting.md) · [Back to index](README.md)
