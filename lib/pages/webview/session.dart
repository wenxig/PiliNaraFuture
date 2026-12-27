bool isBiliPage(Uri? uri) =>
    uri != null &&
    (uri.scheme == 'https' || uri.scheme == 'http') &&
    (uri.host == 'bilibili.com' || uri.host.endsWith('.bilibili.com'));

bool needsLoginCookies(Map<String, String> account, Map<String, String> page) =>
    (account['SESSDATA']?.isNotEmpty ?? false) &&
    const ['SESSDATA', 'DedeUserID', 'bili_jct'].any(
      (key) => account.containsKey(key) && account[key] != page[key],
    );
