import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../content/copy.dart';
import '../design/motion.dart';
import 'studio_app.dart';
import 'studio_clock.dart';
import 'studio_remote.dart';
import 'studio_style.dart';
import 'studio_widgets.dart';

/// Brands: one app and four brands to pick from. The new brand opens out of the icon that was
/// tapped, and takes the name, the icon, the colours, the corners and the letters with it.
///
/// Mirrors the white-label builds of SmartSikshya and Classic Tech. The four brands are made up.
class BrandTab extends StatefulWidget {
  const BrandTab({required this.active, required this.free, super.key});

  /// Whether this is the scene on the screen.
  final bool active;

  /// The space the camera and other things take from the screen.
  final EdgeInsets free;

  @override
  State<BrandTab> createState() => _BrandTabState();
}

class _BrandTabState extends State<BrandTab> with TickerProviderStateMixin {
  /// The brand that fills the screen, and the one that opens over it.
  int _under = 0;
  int _over = 0;

  late final AnimationController _open =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 560),
        value: 1,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed && _under != _over) {
          setState(() => _under = _over);
        }
      });

  /// Picks the second brand once by itself, so it is clear what the icons do.
  late final AnimationController _hint =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1500),
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          _pick(1);
        }
      });
  bool _hinted = false;
  StudioRemote? _remote;

  static const double _dock = 84;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _remote = StudioRemoteScope.of(context);
    _start();
  }

  @override
  void didUpdateWidget(BrandTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    _start();
  }

  void _start() {
    if (widget.active) {
      // The icons beside the phone pick a brand, too.
      _remote
        ?..attach(this, (act, brand) => _pick(brand))
        ..tell(StudioAct.brand, _over);
    } else {
      _remote?.detach(this);
    }
    if (widget.active &&
        !_hinted &&
        !studioHoldStill &&
        !Motion.reduced(context)) {
      _hinted = true;
      unawaited(_hint.forward());
    }
  }

  void _pick(int brand) {
    _hinted = true;
    _hint.stop();
    if (brand == _over) {
      return;
    }
    setState(() {
      _under = _over;
      _over = brand;
    });
    _remote?.tell(StudioAct.brand, brand);
    if (Motion.reduced(context)) {
      _open.value = 0;
      _open.value = 1;
    } else {
      unawaited(_open.forward(from: 0));
    }
  }

  @override
  void dispose() {
    _remote?.detach(this);
    _open.dispose();
    _hint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final night = StudioStyle.of(context).night;
    return LayoutBuilder(
      builder: (context, box) {
        final size = box.biggest;
        final free = widget.free;
        final wide = size.width > size.height;
        final brands = <StudioStyle>[
          for (final brand in StudioStyle.brands) brand.at(night: night),
        ];

        // The icons stand under the app, or beside it on a phone on its side.
        final dock = wide
            ? Rect.fromLTWH(
                size.width - free.right - 12 - _dock,
                free.top,
                _dock,
                size.height - free.vertical,
              )
            : Rect.fromLTWH(
                12,
                size.height - free.bottom - _dock,
                size.width - 24,
                _dock,
              );
        Offset iconAt(int brand) {
          final share = (brand + 0.5) / brands.length;
          return wide
              ? Offset(dock.center.dx, dock.top + dock.height * share)
              : Offset(
                  dock.left + 8 + (dock.width - 16) * share,
                  dock.center.dy,
                );
        }

        final appFree = wide
            ? free.copyWith(right: size.width - dock.left)
            : free.copyWith(bottom: size.height - dock.top + 12);
        Widget app(int brand) => RepaintBoundary(
          key: ValueKey<int>(brand),
          child: StudioLook(
            style: brands[brand],
            child: StudioApp(free: appFree),
          ),
        );

        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            if (_under != _over) app(_under),
            ClipPath(
              key: const ValueKey<String>('over'),
              clipper: _CircleFrom(iconAt(_over), _open),
              child: app(_over),
            ),
            Positioned.fromRect(
              rect: dock,
              child: StudioLook(
                style: brands[_over],
                child: PhoneTile(
                  radius: 30,
                  padding: const EdgeInsets.all(8),
                  child: Flex(
                    direction: wide ? Axis.vertical : Axis.horizontal,
                    children: <Widget>[
                      for (final (i, brand) in brands.indexed)
                        Expanded(
                          child: _BrandButton(
                            brand: brand,
                            // No room for the names on a phone on its side. The app says it.
                            named: !wide,
                            selected: i == _over,
                            onPressed: () => _pick(i),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A circle that grows from [centre] until it covers the whole screen.
class _CircleFrom extends CustomClipper<Path> {
  _CircleFrom(this.centre, this.open) : super(reclip: open);

  final Offset centre;
  final Animation<double> open;

  @override
  Path getClip(Size size) {
    if (open.value >= 1) {
      return Path()..addRect(Offset.zero & size);
    }
    final reach = math.max(
      math.max(centre.distance, (centre - size.topRight(Offset.zero)).distance),
      math.max(
        (centre - size.bottomLeft(Offset.zero)).distance,
        (centre - size.bottomRight(Offset.zero)).distance,
      ),
    );
    return Path()..addOval(
      Rect.fromCircle(
        center: centre,
        radius: reach * Curves.easeInOutCubic.transform(open.value),
      ),
    );
  }

  @override
  bool shouldReclip(_CircleFrom old) =>
      old.centre != centre || old.open != open;
}

class _BrandButton extends StatelessWidget {
  const _BrandButton({
    required this.brand,
    required this.named,
    required this.selected,
    required this.onPressed,
  });

  final StudioStyle brand;
  final bool named;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final style = StudioStyle.of(context);
    return Semantics(
      selected: selected,
      child: StudioTap(
        onPressed: onPressed,
        semanticLabel: '${PhoneCopy.brandsLabel} ${brand.name}',
        focusRadius: 22,
        sink: 0.1,
        builder: (context, states) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Springy(
                value: selected ? 1 : (states.active ? 0.9 : 0.8),
                builder: (context, scale, icon) =>
                    Transform.scale(scale: scale, child: icon),
                child: StudioIcon(brand, size: 48),
              ),
              if (named) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  brand.name,
                  style: style.font(
                    12,
                    weight: selected ? 700 : 550,
                    height: 1.1,
                    color: selected ? style.text : style.muted,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
