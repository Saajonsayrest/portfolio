import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../design/project_colour.dart';
import '../../design/tokens.dart';
import '../../design/typography.dart';
import '../../motion/moved.dart';
import '../../widgets/app_chip.dart';
import '../../widgets/app_icon.dart';
import '../../widgets/listing_card.dart';
import '../../widgets/pressable.dart';
import '../../widgets/site_link.dart';

/// The real app icons of a project. Each one opens its page on Google Play and says so.
///
/// They come into the window the way an app comes onto a phone: dark, with a ring that fills, and
/// then they are ready. The ring is tied to the scroll. An app that is not in a store yet never gets
/// that far, and that is just what the ring says.
class StoreIcons extends StatelessWidget {
  const StoreIcons({
    required this.project,
    required this.size,
    required this.room,
    this.gap = 16,
    super.key,
  });

  final Project project;

  /// The size of an icon, when all of them have [room].
  final double size;
  final double room;
  final double gap;

  /// The most icons a project has. All projects take the size that fits this many.
  static const int _most = 5;

  @override
  Widget build(BuildContext context) {
    final side = math.min(size, (room - gap * (_most - 1)) / _most);
    final ground = projectGround(project);
    final listings = blockListings(project);
    final words = context.type.small.copyWith(
      color: context.colors.text,
      fontSize: 13,
      height: 1.3,
      fontVariations: const <FontVariation>[FontVariation('wght', 600)],
    );
    if (listings.isEmpty) {
      return _Labelled(
        icon: Installing.waiting(
          child: AppIcon(project.icon!, size: side, ground: ground),
        ),
        label: Text(HomeCopy.notReleased, style: words),
      );
    }
    // Every school of SmartSikshya, each leading to the page that lists them with their store links.
    if (project.slug == 'smartsikshya') {
      final between = math.min(gap, 10.0);
      final each = math.min(size, (room - between * 6) / schoolApps.length);
      return Row(
        mainAxisSize: MainAxisSize.min,
        spacing: between,
        children: <Widget>[
          for (final (i, school) in schoolApps.indexed)
            SiteLink(
              href: listings.single.path,
              semanticLabel: '${school.name}. Opens the list of school apps.',
              minSize: Size(each, 48),
              focusRadius: each * 0.23,
              builder: (context, states) => PressMotion(
                states: states,
                lift: 4,
                sink: 0.9,
                child: Installing(
                  turn: i,
                  child: AppTip(
                    name: school.name,
                    icon: school.icon,
                    child: AppIcon(school.icon, size: each, ground: ground),
                  ),
                ),
              ),
            ),
        ],
      );
    }
    final many = listings.length > 1;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: gap,
      children: <Widget>[
        for (final (i, listing) in listings.indexed)
          SiteLink(
            href: listing.path,
            semanticLabel:
                '${listing.name}, ${listingInstalls(listing)}. '
                '${listing.note}. Opens the page of the app.',
            minSize: Size(side, 48),
            focusRadius: side * 0.23,
            builder: (context, states) => _Labelled(
              icon: PressMotion(
                states: states,
                lift: 4,
                sink: 0.9,
                child: Installing(
                  turn: i,
                  child: AppTip(
                    name: listing.name,
                    icon: listing.icon,
                    child: AppIcon(listing.icon, size: side, ground: ground),
                  ),
                ),
              ),
              label: many
                  // The number of installs, never wider than the icon over it.
                  ? SizedBox(
                      width: side,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(listing.installs, style: words),
                      ),
                    )
                  : Text(HomeCopy.onPlay, style: words),
            ),
          ),
      ],
    );
  }
}

class _Labelled extends StatelessWidget {
  const _Labelled({required this.icon, required this.label});

  final Widget icon;
  final Widget label;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: <Widget>[icon, const SizedBox(height: 7), label],
  );
}

/// Draws an app icon as one that is being installed, as far as the page is scrolled.
class Installing extends SingleChildRenderObjectWidget {
  const Installing({required super.child, this.turn = 0, super.key})
    : ready = true;

  /// An app that is still being built. The ring goes round with the scroll and never fills.
  const Installing.waiting({required super.child, super.key})
    : turn = 0,
      ready = false;

  /// Its place in the row. The icons get ready one after the other.
  final int turn;
  final bool ready;

  @override
  RenderInstalling createRenderObject(BuildContext context) =>
      RenderInstalling(turn, ready)
        ..follow(pageAround(context), MediaQuery.sizeOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderInstalling renderObject) {
    renderObject
      ..setTurn(turn, ready)
      ..follow(pageAround(context), MediaQuery.sizeOf(context));
  }
}

class RenderInstalling extends RenderProxyBox with FollowsScroll {
  RenderInstalling(this._turn, this._ready);

  int _turn;
  bool _ready;

  void setTurn(int turn, bool ready) {
    if (turn != _turn || ready != _ready) {
      _turn = turn;
      _ready = ready;
      markNeedsPaint();
    }
  }

  /// Where in the window the first icon starts and where it is ready, from its top. The next ones
  /// come [_after] later, each.
  static const double _from = 0.97;
  static const double _to = 0.7;
  static const double _after = 0.045;

  /// The last part of the way: the ring opens, the light comes on and the icon pops up.
  static const double _pop = 0.8;

  static const Color _white = Color(0xFFFFFFFF);

  @override
  double progressAt(double place, double pixels, ScrollPosition position) {
    final at = (place - pixels) / position.viewportDimension;
    if (!_ready) {
      // One round and a half on the way through the window.
      return (1 - at).clamp(-0.2, 1.2) * 1.5;
    }
    return ((_from - _turn * _after - at) / (_from - _to)).clamp(0.0, 1.0);
  }

  @override
  double get finished => _ready ? 1 : 0.9;

  @override
  void markProgress() => markNeedsPaint();

  // An icon that changes paints itself again and nothing around it.
  @override
  bool get isRepaintBoundary => true;

  @override
  void paint(PaintingContext context, Offset offset) {
    final now = readProgress();
    if (!_ready) {
      super.paint(context, offset);
      _paintRing(
        context.canvas,
        offset,
        film: 0.4,
        from: now * math.pi * 2,
        sweep: math.pi * 0.6,
      );
      return;
    }
    if (now >= 1) {
      super.paint(context, offset);
      return;
    }
    final open = ((now - _pop) / (1 - _pop)).clamp(0.0, 1.0);
    final scale = 0.9 + 0.1 * Curves.easeOutBack.transform(open);
    final middle = size.center(Offset.zero);
    context.pushTransform(
      needsCompositing,
      offset,
      Matrix4.identity()
        ..translateByDouble(middle.dx, middle.dy, 0, 1)
        ..scaleByDouble(scale, scale, 1, 1)
        ..translateByDouble(-middle.dx, -middle.dy, 0, 1),
      (context, offset) {
        super.paint(context, offset);
        _paintRing(
          context.canvas,
          offset,
          film: 0.5 * (1 - open),
          from: 0,
          sweep: math.pi * 2 * math.min(1, now / _pop),
          open: open,
        );
      },
    );
  }

  void _paintRing(
    Canvas canvas,
    Offset offset, {
    required double film,
    required double from,
    required double sweep,
    double open = 0,
  }) {
    final box = offset & size;
    canvas.drawRRect(
      AppIcon.cornersFor(size.width).toRRect(box),
      Paint()..color = SiteColors.ink.withValues(alpha: film),
    );
    final seen = 1 - open;
    if (seen <= 0) {
      return;
    }
    final ring = Rect.fromCircle(
      center: box.center,
      radius: size.width * 0.25 * (1 + open * 0.9),
    );
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = size.width * 0.06 * (1 - open * 0.6);
    canvas
      ..drawOval(ring, line..color = _white.withValues(alpha: 0.32 * seen))
      ..drawArc(
        ring,
        from - math.pi / 2,
        sweep,
        false,
        line..color = _white.withValues(alpha: seen),
      );
  }
}
