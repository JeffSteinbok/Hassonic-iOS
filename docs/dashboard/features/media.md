# Music: accounts, speakers and groups

The Music tab, the speaker Live Activity and the music Siri actions come from
the top-level `media` block. It's optional; omit it if you don't use music.
Everything underneath is stock Home Assistant `media_player`, so any provider
works; the app names it only for presentation.

<img src="../../images/music.png" width="240" alt="Music: what's playing, which speaker, and its volume">

## The `media` block

```yaml
media:
  provider:                       # optional; see music-provider.md
    name: Spotify
  startVolume:                    # optional; see start-volume.md
    floor: 0.2
  accounts:
    - id: alex
      displayName: Alex
      entityId: media_player.spotify_alex
      favorites:
        - { displayName: Discover Weekly, icon: sparkles,
            contentType: playlist, contentId: "spotify:playlist:..." }
      speakers:
        - { entityId: media_player.kitchen, displayName: Kitchen,
            sourceName: Kitchen, icon: hifispeaker.fill }
        - { entityId: media_player.living_room, displayName: Living Room,
            sourceName: Living Room, icon: hifispeaker.2.fill,
            defaultVolume: 0.5,
            proxy: { entityId: media_player.receiver, inputSource: Spotify } }
      groups:
        - { entityId: media_player.downstairs, displayName: Downstairs,
            sourceName: Downstairs, icon: speaker.wave.3.fill,
            memberEntityIds: [media_player.kitchen, media_player.living_room] }
      liveActivityZones: [media_player.downstairs, media_player.kitchen]
```

### Accounts

| Field | Type | Required | Meaning |
|---|---|---|---|
| `id` | string | yes | Unique among the accounts. |
| `displayName` | string | yes | The account's name. Not just a label: with [`speakerClaim`](speaker-claim.md) it's spoken aloud and matched against the reply, so it must match the name the voice assistant knows. |
| `entityId` | entity ID, `media_player.*` | yes | The account's `media_player.*`, such as the Spotify integration's. Anything else is rejected. |
| `favorites` | list of `{displayName, icon, contentType, contentId}` | no | Things to play: a `displayName`, an SF Symbol `icon`, and the `contentType` and `contentId` passed to `media_player.play_media`. |
| `speakers` | list | no | The account's speakers; see below. |
| `groups` | list | no | Speaker groups; see below. |
| `liveActivityZones` | list of entity IDs, max 4 | no | Up to four speakers or groups for the Lock Screen; see [Live Activity zone buttons](live-activity-zones.md). |

### Speakers and groups

| Field | Type | Required | Meaning |
|---|---|---|---|
| `entityId` | entity ID, `media_player.*` | yes | The speaker's or group's `media_player.*`. |
| `displayName` | string | yes | Its name in the app. |
| `icon` | string (SF Symbol) | yes | An SF Symbol. |
| `sourceName` | string | no | Its name in the account's `source_list`, used to send music to it. A speaker or group without one can't be cast to. |
| `isEnabled` | bool | no | Default `true`; `false` hides it. |
| `defaultVolume` | number, 0–1 | speakers only | 0–1. A fixed line-out level the speaker is reset to when music starts. |
| `proxy` | `{entityId, inputSource}` | speakers only | A receiver in front of the speaker: its `entityId` and its `inputSource` for this speaker. The start-volume correction never touches it. |
| `memberEntityIds` | list of entity IDs | groups only | The speakers in the group. |

<!-- nav -->
---

← [`tv_remote`](../cards/tv_remote.md) · [Back to index](../README.md) · [Music provider](music-provider.md) →
