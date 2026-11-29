# `people`

Where everyone in the household is, on one map, with each person's day: their
path and the places they stayed.

<img src="../images/people.png" width="300" alt="The people card: a map and a row for each person">

## Fields

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | `people` |
| `title` | string | no | none | A heading above the card. |
| `entities` | list of entity IDs, `person.*` | no | every `person.*`, sorted by name | Who to show, **in the order given**. |
| `excludeSignedInUser` | bool | no | `true` | Leave out the person tied to the signed-in Home Assistant user. |

## Example

Give it a page of its own and it becomes a tab:

```yaml
pages:
  - id: people
    title: People
    system_icon: person.2.fill
    sections:
      - cards:
          - type: people
```

An explicit list, including yourself:

```yaml
- type: people
  entities: [person.alex, person.sam, person.jordan]
  excludeSignedInUser: false
```

## From a real setup

From the [full household example](https://github.com/JeffSteinbok/Hassonic-Household-Template/blob/main/examples/full-household/dashboard.yaml), a real dashboard, anonymized:

```yaml
- type: people
```

## Notes

- People with no location still appear, as "Away".
- Addresses come from the Companion app's
  `sensor.<device>_geocoded_location`, so someone tracked by something
  without one shows their zone instead.
- Tap a person for their day: a path on the map, and the places they stayed.

<img src="../../images/history.png" width="240" alt="One person's day: their path and the places they stayed">

<!-- nav -->
---

← [`llm_vision_timeline`](llm_vision_timeline.md) · [Back to index](../README.md) · [`room`](room.md) →
