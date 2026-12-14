import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'link_matcher.dart';
import 'nolmu_link.dart';
import 'platform.dart';
import 'resolver.dart';

/// Receives Nolmu links in your app and resolves them to screens.
///
/// Create one instance early, for example in `main`, call [start], and
/// listen to [links]:
///
/// ```dart
/// final nolmu = Nolmu(subdomain: 'brewbird');
///
/// void main() {
///   nolmu.links.listen((link) => router.go('/${link.appPath}'));
///   nolmu.start();
///   runApp(const BrewbirdApp());
/// }
/// ```
///
/// Only links for [subdomain] (on `nolmu.link` and the sibling `nlmu.link`)
/// and on the app's own [domains] are handled; other links are ignored.
class Nolmu {
  /// Creates a client for the app with the given Nolmu [subdomain].
  ///
  /// [domains] are the app's own domains set up in the Nolmu dashboard (for
  /// example `['links.brewbird.app']`), so links on them are handled too.
  ///
  /// [httpClient], [platform] and [incomingLinks] are for tests; leave them
  /// out in an app. [incomingLinks] defaults to the `app_links` stream, which
  /// delivers the link that launched the app and every later one.
  Nolmu({
    required String subdomain,
    List<String> domains = const [],
    http.Client? httpClient,
    NolmuPlatform? platform,
    Stream<Uri>? incomingLinks,
    Duration timeout = const Duration(seconds: 5),
  })  : subdomain = subdomain.toLowerCase(),
        domains = [for (final d in domains) d.toLowerCase().trim()],
        _platform = platform ?? const NolmuPlatform(),
        _incoming = incomingLinks,
        _resolver = NolmuResolver(client: httpClient, timeout: timeout) {
    _resolver.onError = _report;
  }

  /// The app's Nolmu subdomain, for example `brewbird`.
  final String subdomain;

  /// The app's own domains, for example `links.brewbird.app`.
  final List<String> domains;

  final NolmuPlatform _platform;
  final Stream<Uri>? _incoming;
  final NolmuResolver _resolver;
  final _controller = StreamController<NolmuLink>.broadcast();
  final _errors = StreamController<NolmuError>.broadcast();
  StreamSubscription<Uri>? _subscription;

  /// Resolved links, as the app receives them.
  ///
  /// Includes the link that launched the app, every link opened while it
  /// runs, and links passed to [handlePastedText]. Unknown, inactive and
  /// unrelated links are not emitted.
  ///
  /// On Android, a deferred link from [checkDeferredLink] arrives here too.
  /// Handle links only here, and use the result of [checkDeferredLink] just
  /// to know whether one was found, so the same link isn't opened twice.
  Stream<NolmuLink> get links => _controller.stream;

  /// Links for this app that could not be resolved, with the reason.
  ///
  /// For example an unknown or turned-off link ([NolmuErrorKind.unknownLink])
  /// or no connection ([NolmuErrorKind.network]). With the app installed, the
  /// phone opens the app for every path on its link domains, so an unknown
  /// link lands here instead of on Nolmu's link page; show a message if you
  /// want to. Links of other apps and other websites are ignored, not errors.
  ///
  /// In debug builds each error is also printed with `debugPrint`.
  Stream<NolmuError> get errors => _errors.stream;

  void _report(NolmuError error) {
    if (kDebugMode) debugPrint('Nolmu: link not delivered ($error)');
    if (!_errors.isClosed) _errors.add(error);
  }

  /// Starts listening for incoming links.
  ///
  /// Call it once, after subscribing to [links], so the launch link is not
  /// missed. Calling it again has no effect.
  Future<void> start() async {
    if (_subscription != null) return;
    final source = _incoming ?? AppLinks().uriLinkStream;
    _subscription = source.listen((uri) async {
      final link = await resolve(uri, source: NolmuLinkSource.appLink);
      if (link != null && !_controller.isClosed) _controller.add(link);
    });
  }

  /// Whether [uri] is a link for this app: `https://<subdomain>.nolmu.link/...`,
  /// the sibling `https://<subdomain>.nlmu.link/...`, or one of [domains].
  bool isNolmuLink(Uri uri) =>
      nolmuSubdomain(uri) == subdomain || (uri.scheme == 'https' && domains.contains(uri.host.toLowerCase()));

  /// Resolves [uri] to the screen it opens, or returns `null` when it is not
  /// a link for this app, is unknown or turned off, or the network fails.
  Future<NolmuLink?> resolve(Uri uri, {NolmuLinkSource source = NolmuLinkSource.appLink}) {
    if (!isNolmuLink(uri)) return Future.value();
    // a link on the app's own domain is resolved as the same path on its nolmu.link address
    final canonical = nolmuSubdomain(uri) == null ? uri.replace(host: '$subdomain.nolmu.link') : uri;
    return _resolver.resolve(canonical, source, opened: uri);
  }

  /// Looks for a link that was opened before the app was installed.
  ///
  /// Call it once on startup. It does work only on the first launch after
  /// install and returns [NoDeferredLink] on every later launch.
  ///
  /// - **Android:** reads Google Play's Install Referrer. When it carries a
  ///   Nolmu link, the link is resolved and returned as [DeferredLinkFound].
  ///   It is also emitted on [links]: if you already open links from
  ///   [links], don't open it again from this result.
  /// - **iOS:** checks, without reading it and without a prompt, whether the
  ///   clipboard holds a web URL. If so, returns [DeferredLinkNeedsPaste]:
  ///   show a screen with a `NolmuPasteButton` so the person can hand the
  ///   link over with one tap.
  Future<DeferredLinkResult> checkDeferredLink() async {
    if (!await _platform.consumeFirstRun()) return const NoDeferredLink();

    final referrer = await _platform.installReferrer();
    final fromReferrer = linkFromInstallReferrer(referrer);
    if (fromReferrer != null && isNolmuLink(fromReferrer)) {
      final link = await resolve(fromReferrer, source: NolmuLinkSource.installReferrer);
      if (link != null) {
        if (!_controller.isClosed) _controller.add(link);
        return DeferredLinkFound(link);
      }
      return const NoDeferredLink();
    }

    if (await _platform.clipboardHasProbableWebUrl()) return const DeferredLinkNeedsPaste();
    return const NoDeferredLink();
  }

  /// Resolves a link from text the person pasted, for example through
  /// `NolmuPasteButton`, and emits it on [links].
  ///
  /// Returns `null` when the text holds no link for this app.
  Future<NolmuLink?> handlePastedText(String text) async {
    final uri = linkFromPastedText(text);
    if (uri == null || !isNolmuLink(uri)) return null;
    final link = await resolve(uri, source: NolmuLinkSource.paste);
    if (link != null && !_controller.isClosed) _controller.add(link);
    return link;
  }

  /// Stops listening and releases the HTTP client.
  Future<void> dispose() async {
    await _subscription?.cancel();
    _subscription = null;
    await _controller.close();
    await _errors.close();
    _resolver.close();
  }
}
