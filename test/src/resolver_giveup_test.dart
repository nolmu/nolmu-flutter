import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';
import 'package:http/testing.dart';
import 'package:nolmu/nolmu.dart';

/// Nolmu counts a lookup as an app open, so a lookup the SDK gave up on must
/// not reach Nolmu later, when the phone is back online.
void main() {
  final link = Uri.parse('https://acme.nolmu.link/winter');
  const timeout = Duration(milliseconds: 200);

  test('a lookup given up while connecting is never sent', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    var requests = 0;
    server.listen((request) {
      requests++;
      request.response.statusCode = 404;
      request.response.close();
    });

    // the connection hangs until the phone is "online"
    final online = Completer<void>();
    final inner = HttpClient()
      ..connectionFactory = (uri, proxyHost, proxyPort) async => ConnectionTask.fromSocket(
            online.future.then((_) => Socket.connect(server.address, server.port)),
            () {},
          );
    final errors = <NolmuError>[];
    final resolver = NolmuResolver(client: IOClient(inner), timeout: timeout, onError: errors.add);
    addTearDown(resolver.close);

    expect(await resolver.resolve(link, NolmuLinkSource.appLink), isNull);
    expect(errors.single.kind, NolmuErrorKind.network);

    online.complete();
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(requests, 0);

    // and the next lookup works
    await resolver.resolve(link, NolmuLinkSource.appLink);
    expect(requests, 1);
    expect(errors.last.kind, NolmuErrorKind.unknownLink);
  });

  // On a kept connection the system accepts the request while offline and delivers it later, even after a cancel.
  test('every lookup uses its own connection', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    final ports = <int>{};
    server.listen((request) {
      ports.add(request.connectionInfo!.remotePort);
      request.response.statusCode = 404;
      request.response.close();
    });
    final inner = HttpClient()
      ..connectionFactory = (uri, proxyHost, proxyPort) => Socket.startConnect(server.address, server.port);
    final resolver = NolmuResolver(client: IOClient(inner));
    addTearDown(resolver.close);

    await resolver.resolve(link, NolmuLinkSource.appLink);
    await resolver.resolve(link, NolmuLinkSource.appLink);
    expect(ports, hasLength(2));
  });

  test('a lookup that fails after the SDK gave up is not sent again', () async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      await Future<void>.delayed(timeout * 2);
      throw http.ClientException('connection lost');
    });
    final errors = <NolmuError>[];
    final resolver = NolmuResolver(client: client, timeout: timeout, onError: errors.add);

    expect(await resolver.resolve(link, NolmuLinkSource.appLink), isNull);
    await Future<void>.delayed(timeout * 5);
    expect(requests, 1);
    expect(errors, hasLength(1));
  });
}
