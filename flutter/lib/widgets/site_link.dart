import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:url_launcher/link.dart';

import 'pressable.dart';

/// A [Pressable] that is either a real link (when [href] is set) or a plain button.
/// Buttons, chips and text links all take `href` or `onPressed` through this one widget.
class ActionSurface extends StatelessWidget {
  const ActionSurface({
    required this.builder,
    this.href,
    this.onPressed,
    this.onFollow,
    this.semanticLabel,
    this.minSize = const Size(48, 48),
    this.focusRadius = 12,
    this.alignment = Alignment.center,
    super.key,
  }) : assert(
         href == null || onPressed == null,
         'Give an href or an onPressed, not both',
       );

  final PressableBuilder builder;
  final String? href;
  final VoidCallback? onPressed;

  /// Only with an [href]. See [SiteLink.onFollow].
  final VoidCallback? onFollow;
  final String? semanticLabel;
  final Size minSize;
  final double focusRadius;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final target = href;
    if (target != null) {
      return SiteLink(
        href: target,
        onFollow: onFollow,
        builder: builder,
        semanticLabel: semanticLabel,
        minSize: minSize,
        focusRadius: focusRadius,
        alignment: alignment,
      );
    }
    return Pressable(
      builder: builder,
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      minSize: minSize,
      focusRadius: focusRadius,
      alignment: alignment,
    );
  }
}

/// A real anchor. On the web `Link` gives the page an `<a href>` (see `links_web.dart`), so hover
/// shows the address, a middle click opens a new tab and a right click offers "copy link".
///
/// A path such as `/work/` goes through the app's router. Anything with a scheme (`https:`,
/// `mailto:`) leaves the app. Outside links open in a new tab, except `mailto:` and `tel:`.
class SiteLink extends StatelessWidget {
  const SiteLink({
    required this.href,
    required this.builder,
    this.semanticLabel,
    this.onFollow,
    this.minSize = const Size(48, 48),
    this.focusRadius = 12,
    this.alignment = Alignment.center,
    super.key,
  });

  final String href;
  final PressableBuilder builder;
  final String? semanticLabel;

  /// Called each time the link is followed, with a click, a tap, Enter or Space, just before
  /// the page changes. The menu uses it to shut, because a link to the page you are already on
  /// changes nothing else.
  final VoidCallback? onFollow;
  final Size minSize;
  final double focusRadius;
  final Alignment alignment;

  static bool isExternal(String href) => Uri.parse(href).hasScheme;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.parse(href);
    final opensNewTab =
        uri.hasScheme && uri.scheme != 'mailto' && uri.scheme != 'tel';
    return Link(
      uri: uri,
      target: opensNewTab ? LinkTarget.blank : LinkTarget.self,
      builder: (context, followLink) => Pressable(
        builder: builder,
        onPressed: followLink == null
            ? null
            : () {
                onFollow?.call();
                unawaited(followLink());
              },
        isLink: true,
        semanticLabel: semanticLabel,
        minSize: minSize,
        focusRadius: focusRadius,
        alignment: alignment,
      ),
    );
  }
}
