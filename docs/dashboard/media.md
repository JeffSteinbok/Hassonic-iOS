# Music: `media` and `speakerClaim`

The Music tab, the speaker Live Activity and the music Siri actions come from
the top-level `media` block. It's optional; omit it if you don't use music.
Everything underneath is stock Home Assistant `media_player`, so any provider
works; the app names it only for presentation.

![Music: what's playing, which speaker, and its volume](../images/music.png)

## `media`

```yaml
media:
  provider:                       # optional; see below
    name: Spotify
  startVolume:                    # optional; see below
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
| `displayName` | string | yes | The account's name. Not just a label: with [`speakerClaim`](#speakerclaim) it's spoken aloud and matched against the reply, so it must match the name the voice assistant knows. |
| `entityId` | entity ID, `media_player.*` | yes | The account's `media_player.*`, such as the Spotify integration's. Anything else is rejected. |
| `favorites` | list of `{displayName, icon, contentType, contentId}` | no | Things to play: a `displayName`, an SF Symbol `icon`, and the `contentType` and `contentId` passed to `media_player.play_media`. |
| `speakers` | list | no | The account's speakers; see below. |
| `groups` | list | no | Speaker groups; see below. |
| `liveActivityZones` | list of entity IDs, max 4 | no | Up to four speakers or groups for the Lock Screen; see [Live Activity zone buttons](#live-activity-zone-buttons). |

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

## `provider`: naming the music service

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

## `startVolume`: volume when music starts

Handing playback to a speaker lets the music service push its own remembered
level onto it. With Spotify Connect on Echos, a group gets one level for every
member, so a room can come up far quieter than it was left. So when music
starts from the app or Siri, each speaker's level is noted just before the
start. Once it's playing there, anything that went down is put back and
anything still under a floor is raised to it. A speaker is never turned down
this way. A speaker with `defaultVolume` (a fixed line-out) is reset to it,
and its `proxy` (the receiver) is never touched.

```yaml
media:
  startVolume:
    restore: true   # put back what the handoff lowered (default true)
    floor: 0.2      # 0–1; raise anything quieter to this (default 0.2, 0 = off)
  accounts: [...]
```

Omit the block for the defaults. Moving a volume by hand in the first few
seconds cancels the correction, so what you set stands.

For a few seconds after a start, the Now Playing card shows a volume slider
for the speaker it started on, so turning it up doesn't mean scrolling down to
the speaker list.

<img src="../images/music-start-volume.png" width="300" alt="The Now Playing card with a Kitchen volume slider under it">

## Live Activity zone buttons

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

## `speakerClaim`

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

See [Spotify and Alexa](../SPOTIFY_AND_ALEXA.md) for how the claim works.

### What has a default and what doesn't

**`timings` is the only defaulted group.** Those five numbers were measured
against vendor latency rather than chosen, and contain nothing about any
household.

**Everything else in `speakerClaim` is required when the block is present** —
`deviceEntityIds`, both phrases, the matcher, the two reply attributes,
`contentType`, `fallbackContent`. Each names a vendor, a language or a
preference. Defaulting them would ship one household's setup as everyone's
fallback and let a missing field inherit it silently, so a partial block is
rejected by name instead:

```
INVALID hassonic.yaml
  missing "playback" at speakerClaim
```

Omit `speakerClaim` entirely to disable the feature — a single-account
household needs none of it.

`media` is optional too; omit it if the music tab is unused.

**`displayName` on an account is not just a label.** It is spoken aloud when
claiming a speaker (`"Switch to {account}'s account"`) and matched against
the reply, so it has to match the account name the voice assistant knows.

[Back to the dashboard reference](README.md)
