---
title: FAQ
description: Common questions about Hassonic, the unofficial iPhone app for Home Assistant.
---

# Questions

## Is this the official Home Assistant app?

No. Hassonic is an independent, unofficial app made by one person. It isn't
affiliated with or endorsed by Home Assistant, Nabu Casa or the Open Home
Foundation. It works alongside the official Companion app, which you can keep
for notifications and sensors.

## What do I need?

A Home Assistant your iPhone can reach (at home, or from anywhere through Home
Assistant Cloud or your own address), and an iPhone on iOS 26 or later. Each
card needs only its own integration; see the [card types](https://github.com/JeffSteinbok/Hassonic-iOS/blob/main/docs/dashboard/README.md#cards).

## Can I try it without Home Assistant?

Yes. Tap **Try the Demo** on the welcome screen. It shows a made-up home that
works offline, and **Exit Demo** takes you back.

## Does it collect any data?

No. The app talks only to your own Home Assistant. There are no accounts,
analytics or ads, and nothing about your home is sent to the developer. See
the [privacy policy](privacy.md).

## Why a YAML file instead of an editor in the app?

One file you own, versioned however you like, that any household can share.
The app writes a starter from your devices, validates every change, names the
line that's wrong, and keeps the last good version if a new one breaks. The
[dashboard reference](https://github.com/JeffSteinbok/Hassonic-iOS/blob/main/docs/dashboard/README.md) covers every card and option.

## Is my dashboard file private?

Files in Home Assistant's `www` folder, where the `hassonic` folder goes,
are served at `/local/` without a login, to anyone who can reach your Home Assistant. The dashboard holds
entity IDs and names, not passwords, but don't put anything in it you
wouldn't want seen.

## Does it do push notifications?

Not in the public app, so it never asks. Keep using the Companion app for
notifications. A build of your own can add push with your own Firebase
project and relay.

## What is this site doing in my sign-in?

When you log in, Home Assistant checks that the app is who it says it is by
reading a small public page, this site's front page, that names the app's
return address. It holds no data. You can [host your own copy](sign-in-page.md)
and enter its address in the app.

## Is it free?

Yes, and open source under the MIT license. You can also
[build your own](https://github.com/JeffSteinbok/Hassonic-Household-Template#readme), with your own name and app ID, for your
household.

## Something else?

See [Support](support.md).
