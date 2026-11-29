# `people`

Where everyone in the household is, on one map, with each person's day: their
path and the places they stayed.

![Everyone in the household on a map](../../images/people.png)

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

## Notes

- People with no location still appear, as "Away".
- Addresses come from the Companion app's
  `sensor.<device>_geocoded_location`, so someone tracked by something
  without one shows their zone instead.
- Tap a person for their day: a path on the map, and the places they stayed.

![One person's day: their path and the places they stayed](../../images/history.png)

[Back to the dashboard reference](../README.md#card-types)
