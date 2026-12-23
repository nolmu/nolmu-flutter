import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:http/http.dart' as http;

import 'link_matcher.dart';
import 'nolmu_link.dart';

/// Calls Nolmu's Resolve API (`GET https://<subdomain>.nolmu.link/v1/resolve`).
class NolmuResolver {
  /// Creates a resolver that uses [client] for requests.
  ///
  /// [onError] is called with the reason whenever a link for an app can't be
  /// resolved.
  NolmuResolver({http.Client? client, this.timeout = const Duration(seconds: 5), this.onError})
      : _client = client ?? http.Client();

  final http.Client _client;

  /// How long to wait for the Resolve API before giving up.
  final Duration timeout;

  /// Called with the reason when [resolve] returns `null` for a Nolmu link.
  void Function(NolmuError error)? onError;

  /// Resolves [link], or returns `null` when it is not a Nolmu link, is
  /// unknown or inactive, or the request fails.
  ///
  /// It never throws, so a failed lookup never crashes the app; open the home
  /// screen instead. The reason goes to [onError].
  Future<NolmuLink?> resolve(Uri link, NolmuLinkSource source, {Uri? opened}) async {
    final sub = nolmuSubdomain(link);
    if (sub == null) return null;
    void fail(NolmuErrorKind kind, String message) =>
        onError?.call(NolmuError(link: opened ?? link, kind: kind, message: message, source: source));

    final endpoint = Uri.https('$sub.nolmu.link', '/v1/resolve', {
      // the endpoint always lives on nolmu.link, also for sibling nlmu.link links
      'url': link.replace(host: '$sub.nolmu.link').toString(),
      // lets Nolmu count the app open once (deferred links were counted on the page) and by device
      'source': switch (source) {
        NolmuLinkSource.appLink => 'app_link',
        NolmuLinkSource.installReferrer => 'install_referrer',
        NolmuLinkSource.paste => 'paste',
      },
      'platform': Platform.isIOS ? 'ios' : (Platform.isAndroid ? 'android' : 'other'),
    });
    // Completes when the SDK gives up: the request is then cancelled, so it can't
    // reach Nolmu later and count as an app open that never happened.
    final giveUp = Completer<void>();
    final http.Response res;
    try {
      res = await _get(endpoint, giveUp).timeout(timeout);
    } on TimeoutException {
      fail(NolmuErrorKind.network, 'no answer from Nolmu within ${timeout.inSeconds}s');
      return null;
    } catch (e) {
      // ClientException, SocketException, HandshakeException...: never let one reach the app
      fail(NolmuErrorKind.network, '$e');
      return null;
    } finally {
      if (!giveUp.isCompleted) giveUp.complete();
    }
    if (res.statusCode == 404) {
      fail(NolmuErrorKind.unknownLink, 'no active link at ${link.path.isEmpty ? '/' : link.path}');
      return null;
    }
    if (res.statusCode != 200) {
      fail(NolmuErrorKind.server, 'Nolmu answered ${res.statusCode}');
      return null;
    }
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        final canonical = body['link'];
        final appPath = body['app_path'];
        final params = body['params'];
        if (canonical is String && appPath is String && params is Map) {
          return NolmuLink(
            link: Uri.parse(canonical),
            appPath: appPath,
            params: Map<String, Object?>.from(params),
            source: source,
          );
        }
      }
    } on FormatException {
      // falls through to the error below
    }
    fail(NolmuErrorKind.server, 'unreadable answer from Nolmu');
    return null;
  }

  /// Every request gets its own connection. A kept one can be dead after the
  /// app was in the background, and it accepts a request while the phone is
  /// offline and delivers it later, even when the SDK gave up on it.
  ///
  /// A request that fails is sent once more, unless the SDK gave up.
  Future<http.Response> _get(Uri endpoint, Completer<void> giveUp) async {
    Future<http.Response> send() async => http.Response.fromStream(
          await _client.send(
            http.AbortableRequest('GET', endpoint, abortTrigger: giveUp.future)..persistentConnection = false,
          ),
        );
    try {
      return await send();
    } catch (_) {
      if (giveUp.isCompleted) rethrow;
      return send();
    }
  }

  /// Closes the underlying HTTP client.
  void close() => _client.close();
}
