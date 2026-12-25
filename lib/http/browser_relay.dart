/// A user-selected HTTP reverse proxy. Browser fetch cannot speak SOCKS5.
/// Only the packaged Bilibili bridge's target domains are eligible.
final class BrowserRelay {
  const BrowserRelay({this.address = '', this.resources = false});
  final String address;
  final bool resources;
  static BrowserRelay current = const BrowserRelay();

  static bool valid(String address) {
    final uri = Uri.tryParse(address);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.hasFragment ||
        uri.hasQuery ||
        uri.port < 1 ||
        uri.port > 65535 ||
        address.contains(RegExp(r'[\s\\]'))) {
      return false;
    }
    return uri.scheme == 'https' ||
        (uri.scheme == 'http' &&
            const ['localhost', '127.0.0.1', '::1'].contains(uri.host));
  }

  String route(String url, {bool resource = false}) {
    if (address.isEmpty || (!resources && resource)) return url;
    final target = Uri.tryParse(url);
    if (target == null ||
        target.scheme != 'https' ||
        target.port != 443 ||
        target.userInfo.isNotEmpty) {
      return url;
    }
    bool matches(String domain) =>
        target.host == domain || target.host.endsWith('.$domain');
    final cdn = matches('hdslb.com') || matches('bilivideo.com');
    if (!matches('bilibili.com') && !cdn || cdn && !resources) return url;
    return '$address?url=${Uri.encodeComponent(url)}';
  }

  static String media(String url) => current.route(url, resource: true);
}
