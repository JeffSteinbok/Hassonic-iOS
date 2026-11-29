# `cover`

Controls for one cover: a blind, shade, awning or garage door. Open, close and
stop, with its current position.

![A page with a light, a thermostat and an awning](../../images/home.png)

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

## Notes

- Press and hold to send it to 0, 25, 50, 75 or 100%, for covers that report a
  position.
- Works with any `cover.*` entity.

[Back to the dashboard reference](../README.md#card-types)
