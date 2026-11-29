# `room`

A picture of a room with a button on each device, placed where the device is.
Lights glow when they're on. It lives on a room page; see
[Rooms](../README.md#rooms).

![A room: a picture with a button on each device](../../images/room.png)

## Fields

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | `room` |
| `title` | string | no | none | A name for the card. |
| `image` | string (path or URL) | yes | | The picture: a path on Home Assistant (`/local/…` is its `www` folder, so `/local/rooms/kitchen.png` is `/config/www/rooms/kitchen.png`) or a full URL. |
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
          image: /local/rooms/kitchen.png
          hotspots:
            - { entity: light.kitchen_pendants, x: 0.42, y: 0.12 }
            - { entity: water_heater.upper_oven, x: 0.8, y: 0.35, size: large }
          status:
            - { entity: sensor.kitchen_temperature }
            - { entity: sensor.kitchen_air_quality, label: Air }
          actions:
            - { name: All off, icon: power, off: [light.kitchen_pendants] }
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

[Back to the dashboard reference](../README.md#card-types)
