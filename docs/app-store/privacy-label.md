# App Privacy answers

App Store Connect → App Privacy. The answers for the public Hassonic app as
built by the Hassonic Public scheme (push off).

## Data collection

**"Do you or your third-party partners collect data from this app?" → No.**

The label then reads **Data Not Collected**. Why that's accurate:

- The app sends data only to the user's own Home Assistant server, at the
  address the user enters. Apple's definition of "collect" is transmitting
  data off the device in a way that the developer or its partners can access;
  the developer has no access to the user's server.
- No analytics, crash reporting, advertising or attribution SDKs. Firebase
  Messaging is linked (for the household build's push), but the public build
  never starts it (`PushSupport`, `PUSH_ENABLED = NO`), so it sends nothing.
- No account with the developer. Sign-in tokens stay in the iOS Keychain.
- The default sign-in client ID page is fetched by the user's Home
  Assistant, not by the app, and carries no user data.
- Apple Maps (People card) is Apple's service, which App Privacy doesn't ask
  about.
- Speech recognition runs through Apple's framework (on device when
  available) on a user's tap; the text goes only to the user's server.

**Tracking: No.** Nothing links data with other companies' data, and the app
never asks for tracking permission.

## Privacy manifest

`Hassonic/PrivacyInfo.xcprivacy` agrees with the label:

| Key | Value |
|---|---|
| `NSPrivacyTracking` | `false` |
| `NSPrivacyTrackingDomains` | none |
| `NSPrivacyCollectedDataTypes` | none |
| `NSPrivacyAccessedAPITypes` | UserDefaults, reason `CA92.1` (the app's own preferences) |

Firebase's SDKs ship their own manifests.

## When this would change

- **Push notifications** in the public app: a device token would go to a
  shared relay and Firebase, which the developer runs. That's data collected
  (Identifiers → Device ID, App Functionality, not linked to identity) and
  needs a new label and a privacy policy update.
- **Any analytics or crash reporting** added to the app.

## Privacy policy

https://jeffsteinbok.github.io/Hassonic-iOS/privacy.html (`docs/privacy.md`).
