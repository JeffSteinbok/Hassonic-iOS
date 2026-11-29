---
title: Privacy policy
description: Hassonic collects no data. It talks only to your own Home Assistant.
---

# Privacy policy

*Effective 28 November 2026. Applies to the Hassonic app published by Jeff
Steinbok and to this website.*

**In short: Hassonic collects no data.** The developer receives nothing about
you, your home or how you use the app. In App Store terms, the app is **Data
Not Collected**.

## What the app talks to

- **Your own Home Assistant**, at the address you enter. Everything the app
  shows (your devices, rooms, people's locations, music, camera events) comes
  from there, and everything you do goes back there. It goes directly between
  your iPhone and your server; it doesn't pass through any server of ours.
- **The sign-in client ID page**, during login. Your *Home Assistant* (not
  your phone) fetches this page to check the app's return address. By default
  it's this website, hosted on GitHub Pages; GitHub may log that request like
  any web request. You can [host your own](sign-in-page.md).
- **Services you configure yourself**, only if you do: images and links in
  your dashboard, an Assistant gateway you pair, or a music service's app it
  opens.
- **Apple Maps**, for the map on the People card, under Apple's privacy
  policy.

The demo mode uses no network at all except Apple Maps.

## What stays on your iPhone

- Your Home Assistant address and sign-in tokens, in the iOS Keychain.
- Preferences and the last dashboard that loaded, in the app's own storage.

Signing out removes the connection and its tokens. Deleting the app removes
everything.

## What the app doesn't do

- No accounts with us, no analytics, no crash reporting, no advertising, no
  tracking, and no selling or sharing of data.
- The public app doesn't use push notifications and doesn't ask for them.
- The microphone and speech recognition are used only while you speak to the
  Assistant or use the TV remote's voice key; the camera only to scan a
  pairing code. Speech is turned into text on your iPhone when iOS can.

## Your dashboard file is public on your server

Home Assistant serves files in its `www` folder at `/local/` **without a
login**, to anyone who can reach your Home Assistant. Your dashboard YAML and
room pictures live there. They hold entity IDs and names rather than
passwords, but keep that in mind before putting anything sensitive in them.

## This website

This site is static, hosted on GitHub Pages. It sets no cookies and runs no
analytics. GitHub's own privacy statement covers its servers.

## Children

Hassonic isn't directed at children and collects no data from anyone.

## Changes and contact

Changes to this policy are posted here and in the project's history on
GitHub. Questions: [open an issue](https://github.com/JeffSteinbok/Hassonic-iOS/issues).

Hassonic is unofficial and isn't affiliated with Home Assistant, Nabu Casa or
the Open Home Foundation.
