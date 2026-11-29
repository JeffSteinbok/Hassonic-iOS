# Assistant: the microphone on every page

An optional top-level `assistant` block puts a microphone beside the menu on
each page. It opens a hold-to-record sheet that sends a spoken directive and
shows its progress and result. Gateway credentials are paired on each device
and never belong in this file.

```yaml
assistant:
  session: main         # default main
  title: Assistant      # default Assistant
  system_icon: sparkles # default sparkles
```

The app always uses the `hassonic` agent; YAML can't change it, and a legacy
`agent` key is ignored. See [Assistant setup](../../assistant.md) for pairing and
permissions.

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `session` | string | no | `main` | The conversation within the `hassonic` agent. |
| `title` | string | no | `Assistant` | The sheet's title. |
| `system_icon` | string (SF Symbol) | no | `sparkles` | The microphone button's icon. |

While `assistant` is set, the page ID `assistant` is reserved and a page with
it is rejected.

<!-- nav -->
---

← [Speaker claim](speaker-claim.md) · [Back to index](../README.md) · [Validate a dashboard](../workflow/validate.md) →
