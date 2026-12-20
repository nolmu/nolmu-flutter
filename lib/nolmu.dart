/// Deep links for Flutter apps with Nolmu.
///
/// Receive Nolmu links (`https://<subdomain>.nolmu.link/...`), resolve them to
/// the screen and parameters they open, and keep links through an app install
/// with deferred links. See https://docs.nolmu.com/docs/sdks/flutter.
library;

export 'src/link_matcher.dart' show linkFromInstallReferrer, linkFromPastedText, nolmuSubdomain;
export 'src/nolmu_client.dart';
export 'src/nolmu_link.dart';
export 'src/paste_button.dart';
export 'src/paste_screen.dart';
export 'src/platform.dart';
export 'src/resolver.dart';
