// The links and the touches of the site in a real browser. Installed by dom_web.dart.
import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:url_launcher_web/url_launcher_web.dart';
import 'package:web/web.dart' as web;

import 'quiet_semantics.dart';

/// Makes `Link` cheap, and lets a finger move the page at once. Call it before `runApp`.
void installLinksAndTouches() {
  UrlLauncherPlatform.instance = _SiteLauncher();
  const capture = true;
  web.window
    ..addEventListener('pointerdown', _onPointerDown.toJS, capture.toJS)
    ..addEventListener('click', _onClick.toJS, capture.toJS)
    ..addEventListener('keydown', _onKeyDown.toJS, capture.toJS);
}

/// The package puts an `<a>` of its own over every link, as a separate part of the page that has to
/// be moved on every frame: 46 of them on the home page of a phone. The page for screen readers has
/// a real `<a href>` at the same place already. That one is enough for a right click, a middle
/// click and the address in the corner of the window, so here a link is only that.
class _SiteLauncher extends UrlLauncherPlugin {
  @override
  LinkDelegate get linkDelegate => _AnchorLink.new;
}

class _AnchorLink extends StatelessWidget {
  const _AnchorLink(this.link);

  final LinkInfo link;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      link: true,
      linkUrl: link.uri,
      child: link.builder(context, link.isDisabled ? null : _follow),
    ),
  );

  Future<void> _follow() async {
    final uri = link.uri!;
    if (_withKey) {
      // Cmd, Ctrl or Shift and a click: a new tab or window. The browser does that by itself with a
      // real anchor. A picture that is hidden from screen readers has none.
      if (!_onAnchor) {
        await _open(Uri.base.resolveUri(uri), '_blank');
      }
      return;
    }
    if (uri.hasScheme) {
      await _open(uri, link.target == LinkTarget.blank ? '_blank' : '_self');
    } else {
      await pushRouteNameToFramework(null, uri.toString());
    }
  }

  static Future<void> _open(Uri uri, String window) => UrlLauncherPlatform
      .instance
      .launchUrl(uri.toString(), LaunchOptions(webOnlyWindowName: window));
}

/// Whether Cmd, Ctrl, Alt or Shift was held at the last press, and whether it was on an anchor.
bool _withKey = false;
bool _onAnchor = false;

/// The anchor of the page for screen readers that [event] landed on.
web.Element? _anchorOf(web.Event event) {
  final target = event.target;
  return target != null && target.isA<web.Element>()
      ? (target as web.Element).closest('a[id^="flt-semantic-node-"]')
      : null;
}

void _note(web.MouseEvent event) {
  _withKey = event.metaKey || event.ctrlKey || event.shiftKey || event.altKey;
  _onAnchor = _anchorOf(event) != null;
}

void _onClick(web.MouseEvent event) {
  _note(event);
  if (_onAnchor && !_withKey) {
    // Flutter opens the page. Without this the browser would load the whole site again.
    event.preventDefault();
  }
}

void _onKeyDown(web.KeyboardEvent event) {
  _withKey = false;
  _onAnchor = false;
}

const String _tappable = 'flt-tappable';

/// Flutter keeps a press that starts on a button or a link to itself for up to 200 milliseconds, to
/// find out whether a screen reader made it. Under a finger the page then stood still at the start
/// of a swipe, and a button did not answer. A screen reader makes clicks and no touches, so a touch
/// goes to the app at once. So does a press right after a movement, when the page for screen
/// readers may still have the button at its old place.
void _onPointerDown(web.PointerEvent event) {
  _note(event);
  if (semanticsHeld) {
    // Not in the middle of the next swipe.
    holdSemantics();
  } else if (event.pointerType != 'touch') {
    return;
  }
  final target = event.target;
  if (target == null || !target.isA<web.Element>()) {
    return;
  }
  final element = target as web.Element;
  if (element.hasAttribute(_tappable)) {
    // The engine looks for this mark while it handles this very event.
    element.removeAttribute(_tappable);
    Timer.run(() => element.setAttribute(_tappable, ''));
  }
}
