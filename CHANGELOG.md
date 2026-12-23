## 0.3.2

- A lookup the SDK gave up on (no answer within 5 seconds) is now cancelled, and every lookup uses its own
  connection. Before, it could still be sent when the phone came back online, and Nolmu then counted an app open
  that never happened.

## 0.3.1

- A lookup that fails to connect is sent once more. A connection left over from before the app was in the
  background can be dead, and the link then opened the home screen although the phone was online.

## 0.3.0

- `NolmuPasteScreen`: a ready-made full screen for the iOS fresh-install step (title, message, Apple's Paste
  button and Skip). Change any text, the colors, the Paste button's look and the space above the title.
- Lookups send how the link arrived (`source`) and the platform (`platform`), so Nolmu counts an app open
  once and for the right device. No change to your code.

## 0.2.0

- **Fix:** release builds on Android dropped every link, because Flutter adds the `INTERNET` permission to
  debug builds only. The package now declares it, and Android merges it into your app.
- `Nolmu.errors`: a stream of links for your app that could not be delivered, with the reason
  (`NolmuErrorKind.unknownLink`, `network` or `server`). Debug builds also print each one with `debugPrint`.
- The SDK no longer lets any exception from the HTTP client reach your app (before, only timeouts, client
  and format errors were caught).
- `NolmuResolver` takes an optional `onError` callback.
- Docs: a `Navigator` example, and on Android handle deferred links only from `links` (`DeferredLinkFound`
  carries the same link).

## 0.1.0

- First release on pub.dev.
- `Nolmu(domains: [...])`: handle links on the app's own domains (set up in the Nolmu dashboard). They resolve as the same path on the app's nolmu.link address.
- `NolmuLink.location`: the app path and parameters as one router location, for `router.go(link.location)`.
- iOS privacy manifest (`PrivacyInfo.xcprivacy`) declaring the one `UserDefaults` flag the SDK keeps.
- On platforms without the native plugin (web, desktop) the SDK answers "no deferred link" instead of throwing.

## 0.1.0-dev.1

- First pre-release: receive and resolve Nolmu links, `links` stream, `checkDeferredLink` (Android
  Install Referrer, iOS clipboard check), `NolmuPasteButton` (iOS 16+ system paste button).
