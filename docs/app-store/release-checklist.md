# Release checklist

From nothing to a public Hassonic build on TestFlight, then the App Store.
Steps marked **Jeff** need his Apple account in a browser; the rest run from
this repo.

## Once

- [x] **Bundle IDs and signing** through the App Store Connect API, with
      `scripts/asc_public_app.py` (done 2026-11-29):
      - `net.steinbok.Hassonic` (F263Q8N85G) and `net.steinbok.Hassonic.Widgets`
        (3WGWC8V2U9), with no capabilities: the public app has no push, App
        Groups or iCloud, and Live Activities and App Intents need none.
      - App Store profiles "AppStore net.steinbok.Hassonic" and "AppStore
        net.steinbok.Hassonic.Widgets", on the Apple Distribution
        certificate, installed for Xcode. The API key can't use Xcode's cloud
        signing, so the public app is exported with these, signed manually.
        They expire with the certificate (2027-08-30); run the script again
        after renewing it. On another Mac, run it to install them.

      ASC_KEY_PATH=~/.appstoreconnect/private_keys/AuthKey_9L496DA23R.p8 \
      ASC_KEY_ID=9L496DA23R ASC_ISSUER_ID=517f64b1-e6f9-4185-be4e-ef0faa859ae1 \
      scripts/asc_public_app.py          # --check only lists

- [ ] **Jeff: create the app** in App Store Connect → Apps → + → New App.
      The API can't create app records.
      - Platform iOS, name **Hassonic**, primary language English (U.S.)
      - Bundle ID **net.steinbok.Hassonic**
      - SKU `hassonic`
      - User access: full
- [x] **iPhone only for 1.0** (Jeff, 2026-11-28). Public Debug and Public
      Release set `APP_DEVICE_FAMILY = 1` in `Config/Public.xcconfig`, which
      the app and widgets use as `TARGETED_DEVICE_FAMILY`, so the archive's
      `UIDeviceFamily` is `[1]` and App Store Connect asks for no iPad
      screenshots. Steinbok Home (Debug, Release) stays iPhone and iPad.
- [ ] **Fill the listing** from [listing.md](listing.md): subtitle,
      promotional text, description, keywords, URLs, categories, age rating,
      copyright.
- [ ] **App Privacy** from [privacy-label.md](privacy-label.md): Data Not
      Collected; then publish the label.
- [ ] **Screenshots** from demo mode, iPhone only: 6.9" (1320 × 2868,
      iPhone 17 Pro Max) and 6.5" (1284 × 2778 or 1242 × 2688). No iPad.
      `scripts/screenshots.py --device <UDID>` captures in a simulator of
      that size. No real home, no Home Assistant logo, no third-party brands.
- [ ] **Review notes** from [review-notes.md](review-notes.md), with Jeff's
      contact details. Sign-in required: No.

## Each build

1. Start from a clean, up-to-date `main` with CI green.
2. Check the **Hassonic Public** scheme still says who it is: `Config/Public.xcconfig`
   (bundle ID, name, `hassonic.yaml`, push off).
3. Archive and upload:

       ASC_KEY_PATH=~/.appstoreconnect/private_keys/AuthKey_9L496DA23R.p8 \
       ASC_KEY_ID=9L496DA23R ASC_ISSUER_ID=517f64b1-e6f9-4185-be4e-ef0faa859ae1 \
       scripts/testflight.sh --public

   It builds Public Release with the build number `YYYYMMDD.HHmm`, signs it
   with the App Store profiles above and uploads it. `--no-upload` stops at
   an exported `.ipa` to check signing (tried on 2026-11-29: it archives and
   exports, distribution-signed, no push entitlement, background mode `fetch`
   only; on 2026-11-28 with `UIDeviceFamily` `[1]`, iPhone only). Without `--public` it builds Steinbok Home, as before.
4. Wait for processing (App Store Connect → TestFlight). Export compliance is
   answered by the build.
5. **TestFlight:** internal testers (up to 100 on the team) get it straight
   away. External testers and a public link need Beta App Review: use the
   review notes, and "What to Test": "Try the Demo, then connect your own Home
   Assistant."
6. **App Store:** add the build to the version, check the listing and
   screenshots, Submit for Review.

## Before the first submission

- [ ] Run through the demo on a device from a fresh install: every tab,
      a light, the thermostat, music and its Live Activity, Exit Demo.
- [ ] Sign in to a real Home Assistant from a fresh install with the default
      sign-in page, and with no dashboard file: the No dashboard found screen
      and the starter dashboard.
- [ ] The website is live with the sign-in tag (the **Website** check, or
      `curl -s https://jeffsteinbok.github.io/Hassonic-iOS/ | grep redirect_uri`).
- [ ] Known review risk to watch: the binary still bundles a `SpotifyLogo`
      image, shown only when a user's own dashboard sets
      `media.provider.logoAsset: SpotifyLogo`. The demo and screenshots never
      show it. If Review objects, remove the asset and let users serve a logo
      from their own server.
