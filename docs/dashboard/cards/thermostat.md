# `thermostat`

A thermostat: the inside temperature and humidity, the outside temperature, a
Heating, Cooling or Idle pill, the setpoint with − and +, and the modes the
thermostat offers.

<img src="../images/thermostat.png" width="300" alt="A thermostat card: 70° inside, heat to 68° and cool to 74°, in Auto">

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

## From a real setup

From the [full household example](https://github.com/JeffSteinbok/Hassonic-Household-Template/blob/main/examples/full-household/dashboard.yaml), a real dashboard, anonymized:

```yaml
- type: thermostat
  entity: climate.my_ecobee
  title: Thermostat
  outside: sensor.outdoor_weather_temperature
```

## Notes

- Works with any `climate.*` entity: ecobee, Nest, generic thermostats and so on.
- In Auto (heat/cool), it shows both the heat and the cool setpoint, each with
  its own − and +.
- − and + step in whole degrees and send once you stop tapping, so a few taps
  are one change in Home Assistant.
- The mode buttons are the ones the thermostat reports (Heat, Cool, Auto, Off).

<!-- nav -->
---

← [`cover`](cover.md) · [Back to index](../README.md) · [`alarm`](alarm.md) →
