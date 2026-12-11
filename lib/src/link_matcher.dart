/// The domains Nolmu serves app links on.
const nolmuDomains = ['nolmu.link', 'nlmu.link'];

/// Returns the subdomain of [uri] when it is an https Nolmu link, otherwise
/// `null`.
///
/// Both `brewbird.nolmu.link` and the sibling `brewbird.nlmu.link` return
/// `brewbird`.
String? nolmuSubdomain(Uri uri) {
  if (uri.scheme != 'https') return null;
  final host = uri.host.toLowerCase();
  for (final domain in nolmuDomains) {
    final suffix = '.$domain';
    if (host.endsWith(suffix)) {
      final sub = host.substring(0, host.length - suffix.length);
      if (sub.isNotEmpty && !sub.contains('.')) return sub;
    }
  }
  return null;
}

/// Extracts the Nolmu link from a Google Play install referrer string.
///
/// Nolmu's Play Store links carry `referrer=nolmu_link=<link>`. Google Play
/// hands back the decoded value, for example
/// `nolmu_link=https://brewbird.nolmu.link/winter?src=qr`. Returns `null` for
/// any other referrer, such as Play's default `utm_source=google-play`.
Uri? linkFromInstallReferrer(String? referrer) {
  if (referrer == null || referrer.isEmpty) return null;
  const key = 'nolmu_link=';
  String? value;
  if (referrer.startsWith(key)) {
    value = referrer.substring(key.length);
    // a still-encoded value (nolmu_link=https%3A%2F%2F...) is decoded once
    if (value.startsWith('https%3A')) value = Uri.decodeComponent(value);
  } else {
    try {
      value = Uri.splitQueryString(referrer)['nolmu_link'];
    } on FormatException {
      return null;
    }
  }
  if (value == null) return null;
  final uri = Uri.tryParse(value);
  return uri != null && nolmuSubdomain(uri) != null ? uri : null;
}

/// Extracts a Nolmu link from pasted text, which may hold the link alone or
/// surrounded by other words.
Uri? linkFromPastedText(String text) {
  final match = RegExp(r'https://[^\s<>"]+').allMatches(text);
  for (final m in match) {
    final uri = Uri.tryParse(m.group(0)!);
    if (uri != null && nolmuSubdomain(uri) != null) return uri;
  }
  return null;
}
