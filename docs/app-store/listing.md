# Listing

Character limits are App Store Connect's. Counts are for the text as written.

## Name (30)

```
Hassonic
```

## Subtitle (30)

```
Unofficial Home Assistant app
```

29 characters. Says what it works with and that it isn't official, the way
other independent clients do (Domika: "Unofficial Home Assistant app").
Alternatives: `Music, rooms & remote at home` (29), `A native smart home dashboard` (29).

## Promotional text (170, editable any time)

```
Try the Demo on the welcome screen: a made-up home that works without Home Assistant. Then make your own dashboard from your devices in a minute.
```

## Description (4000)

```
Hassonic is a native iPhone app for your Home Assistant home. Music in every room, rooms you can tap, a real TV remote and where everyone is, all laid out in one YAML file you control.

MUSIC IN EVERY ROOM
See what's playing and on which speaker, start a favorite, move music between speakers and set each one's volume. A Live Activity on the Lock Screen and in the Dynamic Island controls playback and switches speakers without opening the app.

ROOMS YOU CAN TAP
Each room is a picture with a button on every device, right where it sits. Lights glow when they're on; a long press opens brightness, fan speed or volume. Room actions like "Movie Time" or "All Off" are one tap.

A REAL TV REMOTE
Your TV and cable box side by side: volume, a round pad, number keys, channel and page rockers, and app tiles that wake the TV and open the app.

WHERE EVERYONE IS
The household on one map, and each person's day: their path and the places they stayed.

SECURITY AT A GLANCE
Arm and disarm your alarm, and read what your cameras saw, day by day, with LLM Vision.

YOUR LAYOUT, IN ONE FILE
Pages, cards, rooms and speakers come from one YAML file on your Home Assistant. Hassonic writes a starter from your own lights, thermostats, covers, people and speakers. Edit the file, pull down, done. If a change has a mistake, the app keeps the last good version and names the line that's wrong.

SIRI AND SHORTCUTS
Play a favorite on a speaker, open any page or launch a TV app from Siri, Shortcuts or a home screen quick action.

PRIVATE BY DESIGN
Hassonic talks only to your own Home Assistant. No account, no analytics, no ads, and nothing about your home is sent to the developer. You sign in on your Home Assistant's own page, and the app keeps its tokens in the iOS Keychain.

TRY IT FIRST
No Home Assistant yet? Tap Try the Demo on the welcome screen to look around a made-up home.

WHAT YOU NEED
A Home Assistant server your iPhone can reach, at home or from anywhere. Each card needs only its own integration; the website lists them.

Hassonic is free and open source (MIT). It is an independent, unofficial app and is not affiliated with, endorsed by or sponsored by Home Assistant, Nabu Casa or the Open Home Foundation. "Home Assistant" is used only to describe compatibility.
```

## Keywords (100, comma-separated, no spaces after commas)

```
smart home,home automation,dashboard,lights,thermostat,speakers,tv remote,yaml,rooms,live activity
```

98 characters. "Home Assistant" is left out on purpose: keywords may not use trademarks
you don't hold (guideline 2.3.7), and the name already appears in the subtitle
and description, which App Store search indexes.

## What's New (first version)

```
The first public version of Hassonic.
```

## URLs

| Field | URL |
|---|---|
| Support URL | https://jeffsteinbok.github.io/Hassonic-iOS/support.html |
| Marketing URL | https://jeffsteinbok.github.io/Hassonic-iOS/ |
| Privacy Policy URL | https://jeffsteinbok.github.io/Hassonic-iOS/privacy.html |

## Everything else

| Field | Answer |
|---|---|
| Primary category | Lifestyle |
| Secondary category | Utilities |
| Price | Free, no in-app purchases |
| Age rating | 4+ (no objectionable content; answer "None" throughout) |
| Copyright | 2026 Jeff Steinbok |
| Content rights | Doesn't contain, show or access third-party content that needs rights (the user's own server's content only) |
| Availability | All countries |
| Export compliance | Already answered in the build (`ITSAppUsesNonExemptEncryption = NO`: only HTTPS/WSS) |

## Screenshots

From demo mode only (made up, no third-party logos or brand names on
screen): Music, a room, Home, Remote, Security, People. Never a real home and
never the Home Assistant logo. `scripts/screenshots.py` takes them in a
simulator. 1.0 is iPhone only, so App Store Connect wants iPhone sizes and
no iPad ones:

| Size | Pixels (portrait) | Simulator |
|---|---|---|
| 6.9" | 1320 × 2868 | iPhone 17 Pro Max |
| 6.5" | 1284 × 2778 or 1242 × 2688 | iPhone 14 Plus (1284 × 2778) |
