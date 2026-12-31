/// The two page families use different encodings for the same preference.
String webThemeQuery(bool dark) =>
    'native.theme=${dark ? 2 : 1}&night=${dark ? 1 : 0}';
