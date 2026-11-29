# `alarm`

An alarm panel: its status, a button for each arm mode it supports, and a
disarm that asks first.

![The alarm and the camera timeline](../../images/security.png)

## Fields

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | `alarm` |
| `entity` | entity ID, `alarm_control_panel.*` | yes | | The alarm panel. |
| `title` | string | no | the entity's friendly name | The card's name. |

## Example

```yaml
- type: alarm
  entity: alarm_control_panel.home_security_system
  title: Alarm
```

## Notes

- The arm buttons (Home, Away, Night and so on) come from the panel's
  `supported_features`, so it only offers what the panel can do.
- Arming, pending, disarming and triggered states are shown as they happen.
- Works with any `alarm_control_panel.*` entity.
- It pairs well with an [`llm_vision_timeline`](llm_vision_timeline.md) on a
  Security page.

[Back to the dashboard reference](../README.md#card-types)
