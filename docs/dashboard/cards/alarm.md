# `alarm`

An alarm panel: its status, a button for each arm mode it supports, and a
disarm that asks first.

<img src="../images/alarm.png" width="300" alt="An alarm card: Armed Home, with Home, Away and Night buttons">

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

## From a real setup

From the [full household example](https://github.com/JeffSteinbok/Hassonic-Household-Template/blob/main/examples/full-household/dashboard.yaml), a real dashboard, anonymized:

```yaml
- type: alarm
  entity: alarm_control_panel.home_security_system
```

## Notes

- The arm buttons (Home, Away, Night and so on) come from the panel's
  `supported_features`, so it only offers what the panel can do.
- Arming, pending, disarming and triggered states are shown as they happen.
- Works with any `alarm_control_panel.*` entity.
- It pairs well with an [`llm_vision_timeline`](llm_vision_timeline.md) on a
  Security page.

<!-- nav -->
---

← [`thermostat`](thermostat.md) · [Back to index](../README.md) · [`llm_vision_timeline`](llm_vision_timeline.md) →
