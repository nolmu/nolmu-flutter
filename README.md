# nolmu

Deep links for Flutter apps, from [Nolmu](https://nolmu.com). A link such as
`https://brewbird.nolmu.link/winter` opens the screen it points to, whether the app is installed or not.

- Receives Nolmu links on iOS (Universal Links) and Android (App Links).
- Turns each link into the screen it opens (`appPath`) and its parameters, ready for your router.
- Deferred links: when someone installs the app from a link, the first launch opens that link. Android
  uses Google Play's Install Referrer. iOS uses Apple's system paste button, which shows no "Allow Paste"
  prompt. Neither uses fingerprinting.

Nolmu replaces Firebase Dynamic Links, which Google shut down in August 2025. The free plan covers 2 apps
and 25,000 clicks a month, and paid plans start at $9 a month for every app you ship.

**Status:** 0.1.0, the first public release. It works end to end on Android, and the iOS native code is
tested on a real iPhone. The API may still change before 1.0; every change goes in the
[changelog](CHANGELOG.md).

Full guide: https://docs.nolmu.com/docs/sdks/flutter

## Install

```bash
flutter pub add nolmu
```

You need a Nolmu app first. Create one in the [dashboard](https://app.nolmu.com) and note its subdomain
(`brewbird` for `brewbird.nolmu.link`).

## Usage

```dart
import 'package:nolmu/nolmu.dart';

// add `domains: ['links.brewbird.app']` if the app has its own domain in the Nolmu dashboard
final nolmu = Nolmu(subdomain: 'brewbird');

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  nolmu.links.listen((link) => router.go(link.location)); // "/offers/winter?campaign=winter"
  nolmu.start();
  runApp(const BrewbirdApp());
}
```

Check once on startup for a link that was opened before the app was installed:

```dart
switch (await nolmu.checkDeferredLink()) {
  case DeferredLinkFound(:final link):
    router.go(link.location);
  case DeferredLinkNeedsPaste():
    router.go('/continue'); // a screen with NolmuPasteButton
  case NoDeferredLink():
    break;
}
```

Link parameters come partly from the shared link, and anyone can edit a URL, so check them before you
act on them.

## Platform setup

Your app has to list your Nolmu domains: see [iOS setup](https://docs.nolmu.com/docs/platforms/ios) and
[Android setup](https://docs.nolmu.com/docs/platforms/android). Turn off Flutter's built-in deep linking
(`FlutterDeepLinkingEnabled` = false on iOS, `flutter_deeplinking_enabled` = false on Android) so links
reach Nolmu before your router.

Requirements: Flutter 3.32 (Dart 3.8), iOS 15 (the paste button needs iOS 16), Android API 24. On web and
desktop the package still runs, and `checkDeferredLink` returns `NoDeferredLink`.

## What it doesn't do

The SDK opens links and finds the link behind a new install. It doesn't create links: use the dashboard,
or the [REST API](https://docs.nolmu.com/docs/api) from your server. It collects no analytics, advertising
IDs or device fingerprints; Nolmu counts clicks on its own servers.

## Support and security

Questions and bugs: [GitHub issues](https://github.com/nolmu/nolmu-flutter/issues) or support@nolmu.com.
Report security problems privately to support@nolmu.com (see https://nolmu.com/security).

## License

Released under the [MIT License](LICENSE). Copyright (c) 2026 Tahir Alvi (Nolmu).

You can use, change and ship this package in free and commercial apps. If you share the source or a
modified copy, keep the copyright notice and the license text with it. The software comes with no
warranty.

The license covers this code only. It gives no rights to the Nolmu name or logo, and the Nolmu service it
connects to is covered by the [Terms of Service](https://nolmu.com/terms).
