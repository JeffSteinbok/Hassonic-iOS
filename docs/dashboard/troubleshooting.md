# Troubleshooting

Parse failures name the offending key and its path, with array indices as `[n]` and
`the top level` for the document root:

| Message | Cause |
|---|---|
| `missing "entity" at pages[0].sections[0].cards[1]` | A required key is absent |
| `version: expected Int, found a value of a different type` | `version: "1"` instead of `version: 1` |
| `pages[0].title: expected a single value, found a value of a different type` | A list or block where a scalar belongs |
| `the top level: The given data was not valid YAML. (8:1: error: scanner: ...)` | YAML syntax, usually a tab used for indentation |
| `Home Assistant returned a web page instead of the dashboard YAML.` | The `/local` route was not registered — Home Assistant was still starting, or the file is not in `www` |

The warning on the dashboard is sticky: it clears only on the next successful fetch,
which happens on the next launch, return to the foreground, or pull-to-refresh.

| What you see | Cause |
|---|---|
| **No dashboard found**, but the file is there | The name doesn't match **Dashboard file** exactly, or `www` is new and Home Assistant hasn't restarted. |
| `Card 'light' requires a light.* entity, not 'switch.kitchen'.` | An entity in the wrong domain for its card. |
| `Every page is a room. ...` | Every page has `room: true`; add one that doesn't. |
| `Dashboard page id 'x' is duplicated.` | Two pages share an `id`. |
| A setting seems to do nothing | Keys are case-sensitive and unknown keys are ignored; check the spelling. |

<!-- nav -->
---

← [Tooling](tooling.md) · [Back to index](README.md) · [Schema](schema.md) →
