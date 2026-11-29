# Music provider: `media.provider`

Everything underneath is stock `media_player`, so the provider is only ever
presentation. `media.provider` is what stops the app telling a Sonos
household to "start playing something in Spotify":

```yaml
media:
  provider:
    name: Spotify
    urlScheme: "spotify:"      # omit and the open-app buttons disappear
    logoAsset: SpotifyLogo     # omit and no logo is shown
  accounts: [...]
```

Omit the whole block and the app names no provider: no logo, no open-app
button, and generic copy ("Start playing something on this speaker"). Only
`name` is required.

The account-switcher's VoiceOver hint is built from the accounts configured
plus this name.

| Field | Type | Required | Default | Meaning |
|---|---|---|---|---|
| `name` | string | yes | | The service's name in the app's copy. |
| `urlScheme` | string | no | none | Opens the service's app; omit and the open-app buttons disappear. |
| `logoAsset` | string | no | none | An image in the app's asset catalog, such as `SpotifyLogo`; omit and no logo is shown. |

<!-- nav -->
---

← [Music](media.md) · [Back to index](../README.md) · [Start volume](start-volume.md) →
