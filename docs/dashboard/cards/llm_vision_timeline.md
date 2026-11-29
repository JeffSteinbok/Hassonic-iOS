# `llm_vision_timeline`

What your cameras saw, from [LLM Vision](https://github.com/valentinfrlch/ha-llmvision):
its timeline of events, with each event's picture and summary, day by day.
Tap an event for its detail.

<img src="../images/llm_vision_timeline.png" width="300" alt="The camera timeline: a row of days, then today's events">

## Fields

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `type` | string | yes | | `llm_vision_timeline` |
| `title` | string | no | none | A heading for the card. |

It takes no entity.

## Example

```yaml
- type: llm_vision_timeline
  title: Security History
```

## From a real setup

From the [full household example](https://github.com/JeffSteinbok/Hassonic-Household-Template/blob/main/examples/full-household/dashboard.yaml), a real dashboard, anonymized:

```yaml
- type: llm_vision_timeline
  title: Security History
```

## Notes

- Needs the LLM Vision custom integration with its timeline turned on. The app
  reads it from Home Assistant at `/api/llmvision/timeline/events` with your
  sign-in, so nothing else is set up for the app.
- It includes "no activity" summaries, so a quiet stretch shows as quiet
  rather than empty.
- It has its own refresh, and opens each event for its detail. Without LLM
  Vision installed the card says so; the rest of the dashboard is unaffected.

<!-- nav -->
---

← [`alarm`](alarm.md) · [Back to index](../README.md) · [`people`](people.md) →
