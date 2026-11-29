# `thermostat`

A thermostat: the inside temperature and humidity, the outside temperature, a
Heating, Cooling or Idle pill, the setpoint with − and +, and the modes the
thermostat offers.

![A page with a light, a thermostat and an awning](../../images/home.png)

## Fields

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | `thermostat` |
| `entity` | entity ID, `climate.*` | yes | | The thermostat. |
| `title` | string | no | the entity's friendly name | The card's name. |
| `outside` | entity ID, `weather.*` or `sensor.*` | no | none | The outside temperature: a `weather.*` entity (its `temperature` attribute) or a `sensor.*` entity (its state). Anything else is rejected. |
| `compact` | bool | no | `false` | `true` draws one row: name, status, − setpoint +. |

## Example

```yaml
- type: thermostat
  entity: climate.downstairs
  title: Downstairs
  outside: weather.home

- type: thermostat
  entity: climate.upstairs
  compact: true
```

## Notes

- Works with any `climate.*` entity: ecobee, Nest, generic thermostats and so on.
- In Auto (heat/cool), it shows both the heat and the cool setpoint, each with
  its own − and +.
- − and + step in whole degrees and send once you stop tapping, so a few taps
  are one change in Home Assistant.
- The mode buttons are the ones the thermostat reports (Heat, Cool, Auto, Off).

[Back to the dashboard reference](../README.md#card-types)
