import 'package:flutter_test/flutter_test.dart';
import 'package:nolmu/nolmu.dart';

void main() {
  group('nolmuSubdomain', () {
    test('reads the subdomain on both Nolmu domains', () {
      expect(nolmuSubdomain(Uri.parse('https://brewbird.nolmu.link/winter')), 'brewbird');
      expect(nolmuSubdomain(Uri.parse('https://Brewbird.NLMU.link/winter')), 'brewbird');
    });

    test('rejects other hosts, nested subdomains and plain http', () {
      expect(nolmuSubdomain(Uri.parse('https://nolmu.link/winter')), isNull);
      expect(nolmuSubdomain(Uri.parse('https://a.b.nolmu.link/winter')), isNull);
      expect(nolmuSubdomain(Uri.parse('https://brewbird.nolmu.link.evil.com/x')), isNull);
      expect(nolmuSubdomain(Uri.parse('http://brewbird.nolmu.link/winter')), isNull);
    });
  });

  group('linkFromInstallReferrer', () {
    test('reads the decoded referrer Google Play returns', () {
      expect(
        linkFromInstallReferrer('nolmu_link=https://brewbird.nolmu.link/winter?src=qr').toString(),
        'https://brewbird.nolmu.link/winter?src=qr',
      );
    });

    test('decodes a still-encoded value', () {
      expect(
        linkFromInstallReferrer('nolmu_link=https%3A%2F%2Fbrewbird.nolmu.link%2Fwinter').toString(),
        'https://brewbird.nolmu.link/winter',
      );
    });

    test('finds the key among other referrer parameters', () {
      expect(
        linkFromInstallReferrer('utm_source=x&nolmu_link=https%3A%2F%2Fbrewbird.nolmu.link%2Fwinter').toString(),
        'https://brewbird.nolmu.link/winter',
      );
    });

    test('ignores organic and foreign referrers', () {
      expect(linkFromInstallReferrer('utm_source=google-play&utm_medium=organic'), isNull);
      expect(linkFromInstallReferrer('nolmu_link=https://evil.example/x'), isNull);
      expect(linkFromInstallReferrer(null), isNull);
      expect(linkFromInstallReferrer(''), isNull);
    });
  });

  group('linkFromPastedText', () {
    test('finds a link alone or inside other text', () {
      expect(linkFromPastedText('https://brewbird.nolmu.link/winter').toString(),
          'https://brewbird.nolmu.link/winter');
      expect(linkFromPastedText('Look: https://brewbird.nlmu.link/winter thanks').toString(),
          'https://brewbird.nlmu.link/winter');
    });

    test('ignores text without a Nolmu link', () {
      expect(linkFromPastedText('https://example.com/winter'), isNull);
      expect(linkFromPastedText('hello'), isNull);
    });
  });
}
