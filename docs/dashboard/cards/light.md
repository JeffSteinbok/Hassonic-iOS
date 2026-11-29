# `light`

A row for one light: its name, an on/off toggle, and whether Home Assistant
can reach it.

<img src="../images/light.png" width="300" alt="A light card: Porch Lights with an on/off switch">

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

## From a real setup

From the [full household example](https://github.com/JeffSteinbok/Hassonic-Household-Template/blob/main/examples/full-household/dashboard.yaml), a real dashboard, anonymized:

```yaml
- type: light
  entity: light.family_room_lights
  title: Family Room Lights
  icon: torchiere

- type: light
  entity: light.patio_lights
  title: Patio Lights
```

## Notes

- Works with any `light.*` entity, whatever integration provides it.
- A light that's unavailable in Home Assistant shows so, and its toggle is
  disabled.
- For a switch, fan or other device, put it on a [`room`](room.md) card as a
  hotspot instead.

<!-- nav -->
---

← [Defaults](../defaults.md) · [Back to index](../README.md) · [`cover`](cover.md) →
