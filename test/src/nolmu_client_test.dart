import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nolmu/nolmu.dart';

/// A platform fake with scripted answers.
class FakePlatform extends NolmuPlatform {
  FakePlatform({this.firstRun = true, this.referrer, this.clipboardUrl = false});

  bool firstRun;
  final String? referrer;
  final bool clipboardUrl;

  @override
  Future<bool> consumeFirstRun() async {
    final value = firstRun;
    firstRun = false;
    return value;
  }

  @override
  Future<String?> installReferrer() async => referrer;

  @override
  Future<bool> clipboardHasProbableWebUrl() async => clipboardUrl;
}

/// Answers like the Resolve API for /winter on brewbird.
MockClient resolveApi({List<Uri>? calls}) => MockClient((request) async {
      calls?.add(request.url);
      final url = Uri.parse(request.url.queryParameters['url'] ?? '');
      if (request.url.host != 'brewbird.nolmu.link' || url.path != '/winter') {
        return http.Response('{"error":"not_found"}', 404);
      }
      return http.Response(
        jsonEncode({
          'link': 'https://brewbird.nolmu.link/winter',
          'app_path': 'offers/winter',
          'params': {...url.queryParameters, 'campaign': 'winter'},
        }),
        200,
      );
    });

void main() {
  group('resolve', () {
    test('resolves a link for this app', () async {
      final nolmu = Nolmu(subdomain: 'brewbird', httpClient: resolveApi(), platform: FakePlatform());
      final link = await nolmu.resolve(Uri.parse('https://brewbird.nolmu.link/winter?src=qr'));
      expect(link?.appPath, 'offers/winter');
      expect(link?.params, {'src': 'qr', 'campaign': 'winter'});
      expect(link?.source, NolmuLinkSource.appLink);
    });

    test('calls the endpoint on nolmu.link for a sibling nlmu.link link', () async {
      final calls = <Uri>[];
      final nolmu = Nolmu(subdomain: 'brewbird', httpClient: resolveApi(calls: calls), platform: FakePlatform());
      expect(await nolmu.resolve(Uri.parse('https://brewbird.nlmu.link/winter')), isNotNull);
      expect(calls.single.host, 'brewbird.nolmu.link');
      expect(calls.single.queryParameters['url'], 'https://brewbird.nolmu.link/winter');
    });

    test('handles links on the app\'s own domain through its nolmu.link address', () async {
      final calls = <Uri>[];
      final nolmu = Nolmu(
        subdomain: 'brewbird',
        domains: ['Links.Brewbird.App'],
        httpClient: resolveApi(calls: calls),
        platform: FakePlatform(),
      );
      expect(nolmu.isNolmuLink(Uri.parse('https://links.brewbird.app/winter')), isTrue);
      expect(await nolmu.resolve(Uri.parse('https://links.brewbird.app/winter?src=qr')), isNotNull);
      expect(calls.single.host, 'brewbird.nolmu.link');
      expect(calls.single.queryParameters['url'], 'https://brewbird.nolmu.link/winter?src=qr');
      expect(nolmu.isNolmuLink(Uri.parse('http://links.brewbird.app/winter')), isFalse);
      expect(nolmu.isNolmuLink(Uri.parse('https://evil.app/winter')), isFalse);
    });

    test('ignores links of other apps without a request', () async {
      final calls = <Uri>[];
      final nolmu = Nolmu(subdomain: 'brewbird', httpClient: resolveApi(calls: calls), platform: FakePlatform());
      expect(await nolmu.resolve(Uri.parse('https://other.nolmu.link/winter')), isNull);
      expect(await nolmu.resolve(Uri.parse('https://example.com/winter')), isNull);
      expect(calls, isEmpty);
    });

    test('returns null for unknown links, bad bodies, errors and timeouts', () async {
      final unknown = Nolmu(subdomain: 'brewbird', httpClient: resolveApi(), platform: FakePlatform());
      expect(await unknown.resolve(Uri.parse('https://brewbird.nolmu.link/nope')), isNull);

      final badBody = Nolmu(
        subdomain: 'brewbird',
        httpClient: MockClient((_) async => http.Response('not json', 200)),
        platform: FakePlatform(),
      );
      expect(await badBody.resolve(Uri.parse('https://brewbird.nolmu.link/winter')), isNull);

      final failing = Nolmu(
        subdomain: 'brewbird',
        httpClient: MockClient((_) async => throw http.ClientException('offline')),
        platform: FakePlatform(),
      );
      expect(await failing.resolve(Uri.parse('https://brewbird.nolmu.link/winter')), isNull);

      final slow = Nolmu(
        subdomain: 'brewbird',
        httpClient: MockClient((_) => Completer<http.Response>().future),
        platform: FakePlatform(),
        timeout: const Duration(milliseconds: 50),
      );
      expect(await slow.resolve(Uri.parse('https://brewbird.nolmu.link/winter')), isNull);
    });
  });

  group('errors stream', () {
    Future<List<NolmuError>> errorsFor(http.Client client, String link, {Duration? timeout}) async {
      final nolmu = Nolmu(
        subdomain: 'brewbird',
        domains: ['links.brewbird.app'],
        httpClient: client,
        platform: FakePlatform(),
        timeout: timeout ?? const Duration(seconds: 5),
      );
      final errors = <NolmuError>[];
      nolmu.errors.listen(errors.add);
      await nolmu.resolve(Uri.parse(link));
      await Future<void>.delayed(Duration.zero);
      await nolmu.dispose();
      return errors;
    }

    test('reports an unknown link with the link as it was opened', () async {
      final errors = await errorsFor(resolveApi(), 'https://links.brewbird.app/nope');
      expect(errors.single.kind, NolmuErrorKind.unknownLink);
      expect(errors.single.link.toString(), 'https://links.brewbird.app/nope');
      expect(errors.single.message, contains('/nope'));
    });

    test('sends a request that failed once more, but not after an answer', () async {
      var calls = 0;
      final nolmu = Nolmu(
        subdomain: 'brewbird',
        httpClient: MockClient((request) async {
          if (++calls == 1) throw http.ClientException('Connection closed before full header was received');
          return resolveApi().get(request.url);
        }),
      );
      expect((await nolmu.resolve(Uri.parse('https://brewbird.nolmu.link/winter')))?.appPath, 'offers/winter');
      expect(calls, 2);

      calls = 0;
      await errorsFor(
        MockClient((_) async {
          calls++;
          return http.Response('{"error":"not_found"}', 404);
        }),
        'https://brewbird.nolmu.link/gone',
      );
      expect(calls, 1);
    });

    test('reports network failures, timeouts and any other exception without throwing', () async {
      final offline = await errorsFor(
        MockClient((_) async => throw http.ClientException('Failed host lookup')),
        'https://brewbird.nolmu.link/winter',
      );
      expect(offline.single.kind, NolmuErrorKind.network);
      expect(offline.single.message, contains('Failed host lookup'));

      final odd = await errorsFor(MockClient((_) async => throw StateError('boom')), 'https://brewbird.nolmu.link/winter');
      expect(odd.single.kind, NolmuErrorKind.network);

      final slow = await errorsFor(
        MockClient((_) => Completer<http.Response>().future),
        'https://brewbird.nolmu.link/winter',
        timeout: const Duration(milliseconds: 50),
      );
      expect(slow.single.kind, NolmuErrorKind.network);
    });

    test('reports unexpected answers as server errors', () async {
      final limited = await errorsFor(
        MockClient((_) async => http.Response('{"error":"rate_limited"}', 429)),
        'https://brewbird.nolmu.link/winter',
      );
      expect(limited.single.kind, NolmuErrorKind.server);
      expect(limited.single.message, contains('429'));

      final bad = await errorsFor(MockClient((_) async => http.Response('not json', 200)), 'https://brewbird.nolmu.link/winter');
      expect(bad.single.kind, NolmuErrorKind.server);
    });

    test('ignores links of other apps and resolved links', () async {
      expect(await errorsFor(resolveApi(), 'https://other.nolmu.link/winter'), isEmpty);
      expect(await errorsFor(resolveApi(), 'https://brewbird.nolmu.link/winter'), isEmpty);
    });
  });

  group('links stream', () {
    test('emits resolved incoming links and skips others', () async {
      final incoming = StreamController<Uri>();
      final nolmu = Nolmu(
        subdomain: 'brewbird',
        httpClient: resolveApi(),
        platform: FakePlatform(),
        incomingLinks: incoming.stream,
      );
      final received = <NolmuLink>[];
      nolmu.links.listen(received.add);
      await nolmu.start();
      incoming
        ..add(Uri.parse('https://other.nolmu.link/winter'))
        ..add(Uri.parse('https://brewbird.nolmu.link/nope'))
        ..add(Uri.parse('https://brewbird.nolmu.link/winter'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(received.map((l) => l.appPath), ['offers/winter']);
      await nolmu.dispose();
      await incoming.close();
    });
  });

  group('checkDeferredLink', () {
    test('Android: resolves the Install Referrer link on the first launch only', () async {
      final platform = FakePlatform(referrer: 'nolmu_link=https://brewbird.nolmu.link/winter?src=play');
      final nolmu = Nolmu(subdomain: 'brewbird', httpClient: resolveApi(), platform: platform);
      final emitted = <NolmuLink>[];
      nolmu.links.listen(emitted.add);

      final first = await nolmu.checkDeferredLink();
      expect(first, isA<DeferredLinkFound>());
      final link = (first as DeferredLinkFound).link;
      expect(link.source, NolmuLinkSource.installReferrer);
      expect(link.params['src'], 'play');

      expect(await nolmu.checkDeferredLink(), isA<NoDeferredLink>());
      await Future<void>.delayed(Duration.zero);
      expect(emitted, hasLength(1));
    });

    test('Android: an organic install has no deferred link', () async {
      final nolmu = Nolmu(
        subdomain: 'brewbird',
        httpClient: resolveApi(),
        platform: FakePlatform(referrer: 'utm_source=google-play&utm_medium=organic'),
      );
      expect(await nolmu.checkDeferredLink(), isA<NoDeferredLink>());
    });

    test('iOS: a probable URL on the clipboard asks for the paste button', () async {
      final nolmu = Nolmu(
        subdomain: 'brewbird',
        httpClient: resolveApi(),
        platform: FakePlatform(clipboardUrl: true),
      );
      expect(await nolmu.checkDeferredLink(), isA<DeferredLinkNeedsPaste>());
    });

    test('pasted text resolves and is emitted with the paste source', () async {
      final nolmu = Nolmu(subdomain: 'brewbird', httpClient: resolveApi(), platform: FakePlatform());
      final link = await nolmu.handlePastedText('https://brewbird.nolmu.link/winter');
      expect(link?.source, NolmuLinkSource.paste);
      expect(await nolmu.handlePastedText('https://example.com/x'), isNull);
    });
  });
}
