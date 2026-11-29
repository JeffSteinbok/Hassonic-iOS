# `light`

A row for one light: its name, an on/off toggle, and whether Home Assistant
can reach it.

![A page with a light, a thermostat and an awning](../../images/home.png)

## Fields

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | `light` |
| `entity` | entity ID, `light.*` | yes | | The light. |
| `title` | string | no | the entity's friendly name | The row's name. |
| `icon` | string | no | a bulb | An [SF Symbol](https://developer.apple.com/sf-symbols/) name for the row instead of the bulb, or `torchiere`, one of the app's own. |

## Example

```yaml
- type: light
  entity: light.family_room_lights
  title: Family Room Lights

- type: light
  entity: light.reading_lamp
  icon: torchiere
```

## Notes

- Works with any `light.*` entity, whatever integration provides it.
- A light that's unavailable in Home Assistant shows so, and its toggle is
  disabled.
- For a switch, fan or other device, put it on a [`room`](room.md) card as a
  hotspot instead.

[Back to the dashboard reference](../README.md#card-types)
