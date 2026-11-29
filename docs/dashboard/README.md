# Dashboard reference

## For agents

These docs are written mainly for AI agents to read and act on: exact
fields, types, defaults and examples. People will find the friendlier
version on the [Hassonic website](https://jeffsteinbok.github.io/Hassonic-iOS/).

## Overview

Hassonic shows what one YAML file on Home Assistant says: its pages (tabs and
rooms), the cards on them, and the music accounts and speakers. The file is
`/config/www/hassonic/dashboard.yaml` on Home Assistant, served at
`/local/hassonic/dashboard.yaml`, beside the `rooms/` and `apps/` pictures; the app
fetches it on launch and on pull-to-refresh, validates it with the same
parser as `scripts/validate_config.sh`, and keeps the last good copy if a new
one fails. Keys are case-sensitive and unknown keys are ignored. For a real,
fully featured file to copy from, see the
[full household example](https://github.com/JeffSteinbok/Hassonic-Household-Template/tree/main/examples/full-household).

## Setup

- [Setup](setup.md): the `/config/www/hassonic/` folder (dashboard, rooms, apps), the file name, and checking it's served

## Structure

- [Structure](structure.md): the top-level keys, pages, sections, shared card fields and rooms
- [Defaults](defaults.md): what has a default and what doesn't

## Cards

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
any `climate.*`, while `llm_vision_timeline` and `tv_remote` need their own
integrations. A card you don't list never touches its integration. An unknown
`type` shows a placeholder and the rest of the dashboard still loads.

## Features

- [Music: accounts, speakers and groups](features/media.md) (`media`)
- [Music provider](features/music-provider.md) (`media.provider`)
- [Start volume](features/start-volume.md) (`media.startVolume`)
- [Live Activity zone buttons](features/live-activity-zones.md) (`liveActivityZones`)
- [Speaker claim](features/speaker-claim.md) (`speakerClaim`)
- [Assistant](features/assistant.md) (`assistant`)

## Workflow

- [Validate](workflow/validate.md): check a file against the app's schema
- [Deploy](workflow/deploy.md): upload it to Home Assistant and verify
- [Simulator](workflow/simulator.md): try it in a booted simulator, with live reload

## Reference

- [Schema](schema.md): every key, type and default in one place
- [Tooling](tooling.md): the scripts at a glance
- [Troubleshooting](troubleshooting.md): error messages and what they mean
