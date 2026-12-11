import 'package:flutter_test/flutter_test.dart';
import 'package:nolmu/nolmu.dart';

NolmuLink _link(String appPath, Map<String, Object?> params) => NolmuLink(
      link: Uri.parse('https://brewbird.nolmu.link/winter'),
      appPath: appPath,
      params: params,
      source: NolmuLinkSource.appLink,
    );

void main() {
  group('location', () {
    test('app path without parameters', () {
      expect(_link('offers/winter', {}).location, '/offers/winter');
    });

    test('parameters become the query', () {
      expect(_link('offers/winter', {'campaign': 'winter', 'n': 3}).location, '/offers/winter?campaign=winter&n=3');
    });

    test('an empty app path is the home screen', () {
      expect(_link('', {}).location, '/');
    });

    test('leading slashes are not doubled', () {
      expect(_link('//invite', {'from': 'ana'}).location, '/invite?from=ana');
    });

    test('values are encoded', () {
      expect(_link('search', {'q': 'flat white & cake'}).location, '/search?q=flat+white+%26+cake');
    });

    test('null values are left out', () {
      expect(_link('invite', {'from': null}).location, '/invite');
    });
  });
}
