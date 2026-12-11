import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'link_matcher.dart';
import 'nolmu_link.dart';

/// Calls Nolmu's Resolve API (`GET https://<subdomain>.nolmu.link/v1/resolve`).
class NolmuResolver {
  /// Creates a resolver that uses [client] for requests.
  NolmuResolver({http.Client? client, this.timeout = const Duration(seconds: 5)})
      : _client = client ?? http.Client();

  final http.Client _client;

  /// How long to wait for the Resolve API before giving up.
  final Duration timeout;

  /// Resolves [link], or returns `null` when it is not a Nolmu link, is
  /// unknown or inactive, or the request fails.
  ///
  /// Network errors and timeouts return `null` rather than throwing, so a
  /// failed lookup never crashes the app; open the home screen instead.
  Future<NolmuLink?> resolve(Uri link, NolmuLinkSource source) async {
    final sub = nolmuSubdomain(link);
    if (sub == null) return null;
    final endpoint = Uri.https('$sub.nolmu.link', '/v1/resolve', {
      // the endpoint always lives on nolmu.link, also for sibling nlmu.link links
      'url': link.replace(host: '$sub.nolmu.link').toString(),
    });
    try {
      final res = await _client.get(endpoint).timeout(timeout);
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body);
      if (body is! Map<String, dynamic>) return null;
      final canonical = body['link'];
      final appPath = body['app_path'];
      final params = body['params'];
      if (canonical is! String || appPath is! String || params is! Map) return null;
      return NolmuLink(
        link: Uri.parse(canonical),
        appPath: appPath,
        params: Map<String, Object?>.from(params),
        source: source,
      );
    } on TimeoutException {
      return null;
    } on http.ClientException {
      return null;
    } on FormatException {
      return null;
    }
  }

  /// Closes the underlying HTTP client.
  void close() => _client.close();
}
