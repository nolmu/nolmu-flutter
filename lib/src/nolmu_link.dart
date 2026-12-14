/// How the app received a [NolmuLink].
enum NolmuLinkSource {
  /// The operating system opened the app from the link (Universal Link on
  /// iOS, App Link on Android).
  appLink,

  /// The link was opened before the app was installed and came back through
  /// Google Play's Install Referrer on the first launch (Android).
  installReferrer,

  /// The person tapped the system paste button after installing the app
  /// from Nolmu's landing page (iOS).
  paste,
}

/// A resolved Nolmu link: the screen the app should open and its parameters.
class NolmuLink {
  /// Creates a resolved link.
  const NolmuLink({
    required this.link,
    required this.appPath,
    required this.params,
    required this.source,
  });

  /// The canonical link, for example `https://brewbird.nolmu.link/winter`.
  final Uri link;

  /// The screen to open, as stored with the link, for example
  /// `offers/winter`.
  final String appPath;

  /// The link's parameters: the query of the shared link, then the link's
  /// stored parameters (stored values win).
  ///
  /// Anyone can add query parameters to a shared link, so treat these values
  /// as untrusted input and check them before acting on them.
  final Map<String, Object?> params;

  /// How the app received the link.
  final NolmuLinkSource source;

  /// [appPath] and [params] as one in-app location, ready for a router:
  /// `offers/winter` with `{campaign: winter}` becomes `/offers/winter?campaign=winter`.
  ///
  /// ```dart
  /// nolmu.links.listen((link) => router.go(link.location));
  /// ```
  ///
  /// An empty [appPath] gives `/`, the app's home. Values are strings; they come
  /// partly from the shared link, so check them before acting on them.
  String get location {
    final path = '/${appPath.replaceFirst(RegExp(r'^/+'), '')}';
    if (params.isEmpty) return path;
    final query = <String, String>{
      for (final e in params.entries)
        if (e.value != null) e.key: e.value.toString(),
    };
    return Uri(path: path, queryParameters: query.isEmpty ? null : query).toString();
  }

  @override
  String toString() => 'NolmuLink($link -> $appPath, $params, ${source.name})';
}

/// The result of [Nolmu.checkDeferredLink].
sealed class DeferredLinkResult {
  const DeferredLinkResult();
}

/// No deferred link: this is not the first launch, or the app was not
/// installed from a Nolmu link.
final class NoDeferredLink extends DeferredLinkResult {
  /// Creates the result for "no deferred link".
  const NoDeferredLink();
}

/// A deferred link was found (Android Install Referrer).
final class DeferredLinkFound extends DeferredLinkResult {
  /// Creates the result for a found link.
  const DeferredLinkFound(this.link);

  /// The resolved link the person opened before installing the app.
  final NolmuLink link;
}

/// The clipboard probably holds the link the person copied on Nolmu's
/// landing page (iOS).
///
/// Show a screen with a `NolmuPasteButton`. iOS reads the clipboard only when
/// the person taps that system button, so no "Allow Paste" prompt appears.
final class DeferredLinkNeedsPaste extends DeferredLinkResult {
  /// Creates the result for "offer the paste button".
  const DeferredLinkNeedsPaste();
}

/// Why a link for this app was not delivered on [Nolmu.links].
enum NolmuErrorKind {
  /// Nolmu has no active link at this path: it was never created, was
  /// deleted, or is turned off. With the app installed, the phone still opens
  /// the app for it, so you may want to show a message.
  unknownLink,

  /// The request to Nolmu failed or timed out: no connection, or on Android a
  /// release build without the `INTERNET` permission.
  network,

  /// Nolmu answered with an unexpected status (for example 429, too many
  /// requests) or a body the SDK could not read.
  server,
}

/// A link for this app that could not be resolved, emitted on [Nolmu.errors].
///
/// The SDK never throws for a failed link. Listen to [Nolmu.errors] to log the
/// reason or to tell the person the link didn't work. In debug builds the SDK
/// also prints each error with `debugPrint`.
class NolmuError {
  /// Creates an error for [link].
  const NolmuError({required this.link, required this.kind, required this.message, required this.source});

  /// The link that was opened, as the app received it.
  final Uri link;

  /// What went wrong.
  final NolmuErrorKind kind;

  /// A short description for logs, for example
  /// `ClientException: Failed host lookup: 'brewbird.nolmu.link'`.
  final String message;

  /// How the app received the link.
  final NolmuLinkSource source;

  @override
  String toString() => 'NolmuError(${kind.name}: $link, $message)';
}
