# `cover`

Controls for one cover: a blind, shade, awning or garage door. Open, close and
stop, with its current position.

<img src="../images/cover.png" width="300" alt="A cover card: Awning, open, with up, stop and down">

## Fields

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | `cover` |
| `entity` | entity ID, `cover.*` | yes | | The cover. |
| `title` | string | no | the entity's friendly name | The card's name. |

## Example

```yaml
- type: cover
  entity: cover.awning
  title: Awning
```

## From a real setup

From the [full household example](https://github.com/JeffSteinbok/Hassonic-Household-Template/blob/main/examples/full-household/dashboard.yaml), a real dashboard, anonymized:

```yaml
- type: cover
  entity: cover.awning
  title: Awning
```

## Notes

- Press and hold to send it to 0, 25, 50, 75 or 100%, for covers that report a
  position.
- Works with any `cover.*` entity.

<!-- nav -->
---

← [`light`](light.md) · [Back to index](../README.md) · [`thermostat`](thermostat.md) →
