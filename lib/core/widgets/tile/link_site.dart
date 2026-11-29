/// The site a [link] is on, as a link tile shows it: its host, without a
/// leading "www." ("https://www.example.com/shop/grill-set" is
/// "example.com"). A link with no host shows as it is written.
String siteOf(Uri link) {
  final host = link.host;
  if (host.isEmpty) return link.toString();
  return host.startsWith(_www) ? host.substring(_www.length) : host;
}

const _www = 'www.';
