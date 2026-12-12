## Unreleased

- `Nolmu(domains: [...])`: handle links on the app's own domains (set up in the Nolmu dashboard). They resolve as the same path on the app's nolmu.link address.

## 0.1.0

- First release on pub.dev.
- `NolmuLink.location`: the app path and parameters as one router location, for `router.go(link.location)`.
- iOS privacy manifest (`PrivacyInfo.xcprivacy`) declaring the one `UserDefaults` flag the SDK keeps.
- On platforms without the native plugin (web, desktop) the SDK answers "no deferred link" instead of throwing.

## 0.1.0-dev.1

- First pre-release: receive and resolve Nolmu links, `links` stream, `checkDeferredLink` (Android
  Install Referrer, iOS clipboard check), `NolmuPasteButton` (iOS 16+ system paste button).
