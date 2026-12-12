# nolmu

Deep links for Flutter apps with [Nolmu](https://nolmu.com). A link such as
`https://brewbird.nolmu.link/winter` opens the right screen in your app, installed or not.

- Receives Nolmu links on iOS (Universal Links) and Android (App Links).
- Resolves each link to the screen it opens (`appPath`) and its parameters.
- Deferred links: Google Play's Install Referrer on Android, and Apple's system paste button on iOS
  (no "Allow Paste" prompt, no fingerprinting).

Full guide: https://docs.nolmu.com/docs/sdks/flutter

## Install

```bash
flutter pub add nolmu
```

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

Check for a link opened before install, once on startup:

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

## Platform setup

Your app must list your Nolmu domains: see [iOS setup](https://docs.nolmu.com/docs/platforms/ios) and
[Android setup](https://docs.nolmu.com/docs/platforms/android). Turn off Flutter's built-in deep linking
(`FlutterDeepLinkingEnabled` = false on iOS, `flutter_deeplinking_enabled` = false on Android).

Requirements: iOS 15 (the paste button needs iOS 16), Android API 24.

## License

MIT
