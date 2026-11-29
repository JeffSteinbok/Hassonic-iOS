# Live Activity zone buttons: `liveActivityZones`

The speaker Live Activity on the lock screen and in the Dynamic Island has
up to four one-tap zone buttons. Pick them per account with
`liveActivityZones`, in the order you want them:

```yaml
media:
  accounts:
    - id: alex
      ...
      liveActivityZones:
        - media_player.kitchen
        - media_player.living_room
        - media_player.downstairs   # groups are fine too
```

Each entry must be one of that account's enabled speakers or groups that has
a `sourceName`, since the button casts to it. You can list at most four, and
no entry twice. Anything else is rejected by name.

Omit it, and the first four castable zones are used, groups first. A
household with several groups gets only groups that way, which is usually
not what you want on a lock screen.

A listed zone that Home Assistant reports as unavailable is left off the
row rather than replaced, so the buttons never show a zone nobody picked.

<!-- nav -->
---

← [Start volume](start-volume.md) · [Back to index](../README.md) · [Speaker claim](speaker-claim.md) →
