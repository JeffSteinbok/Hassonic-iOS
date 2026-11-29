---
title: Hosting your own sign-in page
description: How Home Assistant checks Hassonic during login, and how to host the page it checks yourself.
---

# Hosting your own sign-in page

When you log in, Home Assistant needs to know the app asking for your
account is allowed to receive the login. It uses **IndieAuth**: the app
identifies itself with a *client ID*, which is the address of a web page, and
Home Assistant reads that page to find the addresses it may send you back to.

Hassonic's default client ID is this website's front page,
`https://jeffsteinbok.github.io/Hassonic-iOS/`. You don't have to depend on
it: any page that carries the right tag works, and you can point the app at
yours.

## What the page needs

One tag in its `<head>`, naming the app's return address:

```html
<!DOCTYPE html>
<html>
<head>
  <meta charset="utf-8">
  <link rel="redirect_uri" href="hassonic://auth-callback">
  <title>Hassonic sign-in</title>
</head>
<body>Hassonic's sign-in client ID.</body>
</html>
```

- `hassonic://auth-callback` is where Home Assistant sends the login code: the
  app's URL scheme, `hassonic`, and the path `auth-callback`. A build with its
  own scheme (see [Build your own](https://github.com/JeffSteinbok/Hassonic-Household-Template#readme)) returns to
  `<scheme>://auth-callback` instead, so its page must name that. A page can
  carry several tags, one per build.
- Put the tag near the top. Home Assistant reads only the start of the page.
- The page holds no secrets, and nothing is posted to it. Home Assistant
  fetches it (your server does, not your phone) each time someone logs in.

## Where to host it

The client ID must be a web address Home Assistant can fetch: `https://` with a
domain name, or `http://` on your local network.

- **GitHub Pages, Netlify or any static host:** publish the file and use its
  address, such as `https://yourname.github.io/hassonic-signin/`.
- **Your own Home Assistant:** save it as `www/hassonic-signin.html` and use
  `https://<your-home-assistant>/local/hassonic-signin.html`. Home Assistant
  fetches it from itself, so it must be able to reach that address.

## Point the app at it

In Hassonic: Settings (or the connect screen) → **Advanced Connection
Settings** → **Sign-in client ID**. Enter the page's address exactly, trailing
slash and all, then disconnect and **log in again**. Home Assistant ties the
login to the exact client ID, so the app keeps the one each server's login
used, and a change only takes effect at the next login.

A build of your own can make it the default with `HA_OAUTH_CLIENT_ID` in
`Config/Local.xcconfig`.

## Check it

- Open the page in a browser and view its source: the tag must be there.
- If the login page says the redirect isn't allowed, the tag is missing, names
  a different scheme, or Home Assistant couldn't fetch the page.

> This website's front page is the live default. Its source,
> [`docs/index.html`](https://github.com/JeffSteinbok/Hassonic-iOS/blob/main/docs/index.html),
> keeps the tag first in its `<head>`, and CI fails any change that removes it.
