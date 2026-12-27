// The site's pages live at addresses that end in a slash: `/work/`. The prerendered pages, the
// canonical links, the sitemap and the server's redirects all say so. The router says `/work`.
// These two helpers let the address bar keep the slash while the router keeps its own form.
//
// Plain Dart, no browser code, so `flutter test` can check it. The browser side is in dom_web.dart.

/// Where the path ends: at the first `?` or `#`, or at the end of the address.
int _pathEnd(String url) {
  final cut = url.indexOf(RegExp('[?#]'));
  return cut < 0 ? url.length : cut;
}

/// `/work` becomes `/work/`. The query and the fragment stay as they are.
///
/// An address that already ends in a slash stays. So does the last part that looks like a file
/// (`/og/home.png`), since a file has no slash after it.
String withTrailingSlash(String url) {
  final end = _pathEnd(url);
  final path = url.substring(0, end);
  if (path.isEmpty || path.endsWith('/')) {
    return url;
  }
  if (path.substring(path.lastIndexOf('/') + 1).contains('.')) {
    return url;
  }
  return '$path/${url.substring(end)}';
}

/// `/work/` becomes `/work`. The root `/` stays as it is.
String withoutTrailingSlash(String url) {
  final end = _pathEnd(url);
  final path = url.substring(0, end);
  if (path.length <= 1 || !path.endsWith('/')) {
    return url;
  }
  return '${path.substring(0, path.length - 1)}${url.substring(end)}';
}
