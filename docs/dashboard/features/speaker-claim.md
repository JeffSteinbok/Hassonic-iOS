# Speaker claim: `speakerClaim`

Only for a household where several accounts share speakers (Echos, for
example) and a speaker has to be switched to an account by voice before it
plays. A single-account household omits it.

```yaml
speakerClaim:
  deviceEntityIds: [media_player.kitchen_echo]
  command:      { contentType: custom, phrase: "Switch to {account}'s account" }
  confirmation: { timestampAttribute: last_called_timestamp,
                  responseAttribute:  last_called_response,
                  matches: "in {account}'s account" }
  playback:     { phrase: "Play {content} on Spotify on {speaker}",
                  fallbackContent: "Your Favourites" }
  timings:      { replyTimeoutSeconds: 16, ... }     # optional
```

See [Spotify and Alexa](../../SPOTIFY_AND_ALEXA.md) for how the claim works.

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `deviceEntityIds` | list of entity IDs | yes | | The devices that take the claim command, e.g. Echos. |
| `command.contentType` | string | yes | | The `media_content_type` the command is sent with, e.g. `custom`. |
| `command.phrase` | string | yes | | What's said; `{account}` is the account's `displayName`. |
| `confirmation.timestampAttribute` | string | yes | | The device attribute that changes when it replies. |
| `confirmation.responseAttribute` | string | yes | | The attribute holding the reply. |
| `confirmation.matches` | string | yes | | Text the reply must contain; `{account}` as above. |
| `playback.phrase` | string | yes | | What's said to start music; `{content}` and `{speaker}`. |
| `playback.fallbackContent` | string | yes | | What `{content}` is when nothing in particular was picked. |
| `timings.replyTimeoutSeconds` | number | no | `16` | How long to wait for a reply. |
| `timings.pollIntervalMs` | int | no | `500` | How often to look for it. |
| `timings.commandCooldownMs` | int | no | `1500` | The gap between commands. |
| `timings.settleSeconds` | number | no | `3` | The wait after a claim before playing. |
| `timings.attemptsPerDevice` | int | no | `2` | Tries per device. |

See [Defaults](../defaults.md) for why only `timings` has defaults.

<!-- nav -->
---

← [Live Activity zone buttons](live-activity-zones.md) · [Back to index](../README.md) · [Assistant](assistant.md) →
