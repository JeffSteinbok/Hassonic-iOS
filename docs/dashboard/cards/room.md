# `room`

A picture of a room with a button on each device, placed where the device is.
Lights glow when they're on. It lives on a room page; see
[Rooms](../structure.md#rooms).

<img src="../images/room.png" width="300" alt="A room card: a living room picture with buttons on its lights and speaker">

## Fields

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | `room` |
| `title` | string | no | none | A name for the card. |
| `image` | string (path or URL) | yes | | The picture: a path on Home Assistant (`/local/…` is its `www` folder, so `/local/hassonic/rooms/kitchen.png` is `/config/www/hassonic/rooms/kitchen.png`) or a full URL. |
| `hotspots` | list | yes | | One button each; see below. |
| `status` | list of `{entity, label?}` | no | none | Chips above the picture, each an entity's state, with an optional `label` (string). |
| `actions` | list | no | none | Buttons under the picture; see below. |

### `hotspots`

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `entity` | entity ID, any domain | yes | | One entity can have several hotspots. |
| `x`, `y` | number, 0–1 | yes | | The button's centre as a fraction (0 to 1) of the picture's width and height. Outside 0 to 1 is rejected. |
| `label` | string | no | the friendly name | What VoiceOver reads. |
| `icon` | string (SF Symbol) | no | one for the entity's domain | A bulb for a light, a fan, a speaker, and so on. |
| `size` | `regular` or `large` | no | `regular` | The button's size. |

### `actions`

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `name` | string | yes | | The button's label. |
| `icon` | string (SF Symbol) | no | none | |
| `on` | list of entity IDs | no | none | Entities to turn on. |
| `off` | list of entity IDs | no | none | Entities to turn off. |
| `script` | entity ID, `script.*` | no | none | A script to run instead. |

## Example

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
            - { entity: water_heater.upper_oven, x: 0.8, y: 0.35, size: large }
          status:
            - { entity: sensor.kitchen_temperature }
            - { entity: sensor.kitchen_air_quality, label: Air }
          actions:
            - { name: All off, icon: power, off: [light.kitchen_pendants] }
```

## From a real setup

The main bedroom from the [full household example](https://github.com/JeffSteinbok/Hassonic-Household-Template/blob/main/examples/full-household/dashboard.yaml), a real dashboard, anonymized:

```yaml
- id: main_bedroom
  title: Main Bedroom
  system_icon: bed.double.fill
  room: true
  sections:
  - cards:
    - type: room
      title: Main Bedroom
      image: /local/hassonic/rooms/main_bedroom.png
      hotspots:
      - { entity: light.main_bedroom_bedside_torches, icon: torchiere, x: 0.0886, y: 0.1055 }
      - { entity: light.main_bedroom_bedside_torches, icon: torchiere, x: 0.9030, y: 0.1055 }
      - { entity: light.main_bedroom_cans, icon: light.recessed.fill, x: 0.4321, y: 0.1899 }
      - { entity: light.main_bedroom_cans, icon: light.recessed.fill, x: 0.5654, y: 0.1899 }
      - { entity: fan.main_bedroom_ceiling_fan, icon: fan.ceiling.fill, size: large, x: 0.4996, y: 0.6631 }
      - { entity: light.main_bedroom_ceiling_fan_light, icon: fan.and.light.ceiling.fill, x: 0.6498, y: 0.6631 }
      - { entity: light.main_bedroom_dresser_torch, icon: torchiere, x: 0.9283, y: 0.8500 }
      - { entity: media_player.main_bedroom, x: 0.6414, y: 0.8968 }
      - { entity: fan.main_bedroom_fan, label: Tower Fan, x: 0.8776, y: 0.7347 }
      status:
      - { entity: sensor.main_bedroom_temperature }
      actions:
      - name: Lights Off
        icon: lightbulb.slash.fill
        off: [light.main_bedroom_bedside_torches, light.main_bedroom_cans, light.main_bedroom_dresser_torch, light.main_bedroom_ceiling_fan_light]
      - name: Reading
        icon: book.fill
        on: [light.main_bedroom_bedside_torches]
        off: [light.main_bedroom_cans, light.main_bedroom_dresser_torch, light.main_bedroom_ceiling_fan_light]
      - name: Bedtime
        icon: moon.fill
        on: [fan.main_bedroom_ceiling_fan]
        off: [light.main_bedroom_bedside_torches, light.main_bedroom_cans, light.main_bedroom_dresser_torch, light.main_bedroom_ceiling_fan_light]
```

## Notes

- Lights, fans, switches, input booleans, speakers and covers toggle on a
  tap; a long press opens brightness, speed or volume where the device has
  them. Anything else (an oven, a sensor) opens its sheet on a tap, so a stray
  tap can't start an oven.
- To place hotspots, open the picture in any editor that shows the pointer's
  position, and divide by the picture's width and height.
- A photo or a floor-plan render both work. Pictures in `www` are public, like
  the dashboard file.

<!-- nav -->
---

← [`people`](people.md) · [Back to index](../README.md) · [`tv_remote`](tv_remote.md) →
