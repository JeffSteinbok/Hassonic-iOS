# Defaults: what has one and what doesn't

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
INVALID dashboard.yaml
  missing "playback" at speakerClaim
```

Omit `speakerClaim` entirely to disable the feature — a single-account
household needs none of it.

`media` is optional too; omit it if the music tab is unused.

**`displayName` on an account is not just a label.** It is spoken aloud when
claiming a speaker (`"Switch to {account}'s account"`) and matched against
the reply, so it has to match the account name the voice assistant knows.

Elsewhere, an optional key's default is in its page's field table. A few to
know: a page's `room` is `false`; a card's `title` is the entity's friendly
name; `people` shows every `person.*` but the signed-in user;
`media.startVolume` restores and has a `0.2` floor; `assistant` uses session
`main`.

<!-- nav -->
---

← [Structure](structure.md) · [Back to index](README.md) · [`light`](cards/light.md) →
