# Nolmu Flutter example

A one-screen app that shows what the `nolmu` package hands your app: every link it receives, and the
deferred link check on first launch. Use it to see the SDK work before you add it to your own app.

## What it shows

- **Received links.** Each Nolmu link that opens the app appears as a card with the screen it opens
  (`appPath`), the full link, its parameters and how it arrived (`via ...`).
- **Deferred link.** On launch the app calls `checkDeferredLink()` and shows `Found: <appPath>`, `None`, or,
  on iOS, the paste button (`NolmuPasteButton`) when a link may be on the clipboard.

The code is in [`lib/main.dart`](lib/main.dart), about 90 lines.

## Run it with your own Nolmu app

The example is set up for Nolmu's test subdomain `sdk-example`, which only verifies our own signing keys. To
see links open the app on your device, point it at an app of your own:

1. Create an app in the [Nolmu dashboard](https://app.nolmu.com) (free for 2 apps) and note its subdomain,
   for example `myapp` for `myapp.nolmu.link`.
2. In the app's settings, enter this example's bundle ID and Team ID (iOS) and package name and SHA-256
   fingerprint (Android). Change the bundle ID and package name first if you sign with your own team.
3. Replace `sdk-example` with your subdomain in three places:
   - `lib/main.dart`: `Nolmu(subdomain: 'myapp')`
   - `ios/Runner/Runner.entitlements`: `applinks:myapp.nolmu.link`
   - `android/app/src/main/AndroidManifest.xml`: `android:host="myapp.nolmu.link"`
4. Create a link in the dashboard, for example `/winter` opening `offers/winter`.
5. Run it on a phone: `flutter run`.

The full setup, including the files Nolmu hosts for Apple and Android, is in the
[Flutter guide](https://docs.nolmu.com/docs/sdks/flutter).

## What to expect

| You do | The app shows |
|---|---|
| Tap `https://myapp.nolmu.link/winter` in Notes, Messages or WhatsApp with the app installed | A card titled `offers/winter`, with the link's parameters |
| Tap the same link with the app closed | The app starts and shows the same card |
| iOS: uninstall, tap the link, install again (`flutter run` is fine), open the app | The paste button; tap it and the card for `offers/winter` appears |
| Android: uninstall, tap the link, install from Google Play (an internal testing track works), open the app | `Found: offers/winter`. Builds installed with `flutter run` have no Play install referrer, so they show `None` |
| Open the app without tapping a link | `Deferred link: None` and the hint under Received links |

## When a link opens the browser instead of the app

- **iOS:** the entitlements must list your domain, and the bundle ID and Team ID in the dashboard must match
  the build. Apple caches the association file, so after a change, delete the app and install it again. A
  link pasted into Safari's address bar never opens an app; tap it from another app.
- **Android:** the SHA-256 fingerprint in the dashboard must be the one the build is signed with (debug and
  release keys differ). Check with `adb shell pm get-app-links <package>`.
- **Both:** the dashboard's setup checks for your app list what is missing.

More fixes: [Universal Links and App Links not working](https://nolmu.com/blog/universal-links-app-links-not-working).
