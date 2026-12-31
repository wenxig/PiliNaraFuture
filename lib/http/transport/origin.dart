/// Only the Bilibili API families can receive an app-managed identity. Decide
/// on the resolved URI before touching the account store or signing parameters.
enum AccountDestination {
  web,
  app,
  anonymous;

  static AccountDestination of(Uri uri) {
    if (uri.scheme != 'https' ||
        uri.port != 443 ||
        uri.userInfo.isNotEmpty ||
        !isBiliDomain(uri.host)) {
      return anonymous;
    }
    return uri.host == 'app.bilibili.com' ? app : web;
  }

  static bool isBiliDomain(String host) =>
      host == 'bilibili.com' || host.endsWith('.bilibili.com');
}
