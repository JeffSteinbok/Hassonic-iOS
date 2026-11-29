# App Review notes

Paste into App Store Connect → the version → **App Review Information →
Notes**. Sign-in required: **No** (the demo needs no account). Leave the demo
account fields empty.

```
Hassonic is a client for Home Assistant (home-assistant.io), the free, open-source home automation server that people run on their own hardware at home. Each user connects the app to their own server and signs in on that server's own login page; there is no Hassonic account or service.

You don't need a Home Assistant server to review the app:

1. Launch the app and tap "Try the Demo" on the welcome screen.
2. A made-up home opens, marked "Demo: a made-up home" in a banner at the top. It runs entirely on the device, with no network.
3. Every tab works:
   - Music: what's playing, Play Something Else, Browse, and speaker volume. Tap "Playing on Kitchen" to move the music to another speaker.
   - Home: tap the Porch Lights switch, the thermostat's + and −, and the awning's buttons. Tap Living Room for a room picture with a button on each device.
   - Remote: a TV and cable box remote.
   - Security: the alarm (arm and disarm) and a camera event timeline; tap an event.
   - People: a map, and each person's day (tap a person).
4. "Exit Demo" in the banner returns to the welcome screen.

Live Activity: while music plays, the app shows a Now Playing Live Activity on the Lock Screen and in the Dynamic Island, with play/pause and buttons that switch speakers. Playing music in the demo starts it. The "fetch" background mode only refreshes and ends that Live Activity once the music stops while the app is in the background.

Permissions: the app asks for the microphone and speech recognition only when the user presses a voice key (the Assistant, or the cable box remote's microphone key; in the demo the latter is visible but sends nothing anywhere), and for the camera only to scan a pairing QR code for the optional Assistant. It does not use push notifications or location, and doesn't ask for them.

Privacy: the app collects no data. It talks only to the user's own Home Assistant server.

Hassonic is an independent, unofficial app. It is not affiliated with Home Assistant, Nabu Casa or the Open Home Foundation; "Home Assistant" describes compatibility only, and their logo isn't used. It is free and open source: https://github.com/JeffSteinbok/Hassonic-iOS
```

## Contact

| Field | Value |
|---|---|
| First and last name | Jeff Steinbok |
| Phone, email | Jeff's (enter in App Store Connect; not kept in the repo) |

## If Review pushes back

| Likely question | Answer |
|---|---|
| 2.1, can't test without a server | The demo: steps 1–4 above. |
| 4.2, minimum functionality | Native SwiftUI throughout: Live Activity, App Intents (Siri and Shortcuts), room plans, remote, maps, offline demo. Not a web view. |
| 5.2.1, third-party marks | No Home Assistant logo anywhere. Screenshots and the demo carry no brand names or logos. The name is used only to say what the app works with, with a non-affiliation line in the description. |
| Background mode "fetch" | Ends the Now Playing Live Activity once playback stops while the app is away. |
| Microphone, speech, camera | Only on a user's tap: voice keys, and QR pairing for the optional Assistant. |
