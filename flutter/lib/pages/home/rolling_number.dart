import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../../motion/moved.dart';
import '../../motion/when_seen.dart';

/// Words that begin with a number, such as "110,000+ installs". The number counts up once, when it
/// comes into the window.
///
/// It is not tied to the scroll like the rest of its block: a visitor who stops half way would read a
/// number that is not true. The real words are the child. They give it its size, and a screen reader
/// only ever hears them.
class RollingNumber extends StatefulWidget {
  const RollingNumber(this.words, {required this.style, super.key});

  final String words;
  final TextStyle style;

  /// 110000 becomes "110,000".
  static String written(int number) => number.toString().replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+$)'),
    (match) => '${match[1]},',
  );

  @override
  State<RollingNumber> createState() => _RollingNumberState();
}

class _RollingNumberState extends State<RollingNumber>
    with SingleTickerProviderStateMixin, WhenSeen {
  late final AnimationController _count = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _counted = false;

  static final RegExp _number = RegExp(r'^\d[\d,]*');

  @override
  double get seenFrom => 0.97;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (holdStill(context)) {
      _counted = true;
      _count.value = 1;
    }
  }

  @override
  void onSeen() {
    if (!_counted) {
      _counted = true;
      _count.forward();
    }
  }

  @override
  void dispose() {
    _count.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.words;
    final text = Text(words, style: widget.style);
    final number = _number.stringMatch(words);
    if (number == null) {
      return text;
    }
    return _Rolling(
      count: _count,
      total: int.parse(number.replaceAll(',', '')),
      rest: words.substring(number.length),
      style: DefaultTextStyle.of(context).style.merge(widget.style),
      scaler: MediaQuery.textScalerOf(context),
      child: text,
    );
  }
}

class _Rolling extends SingleChildRenderObjectWidget {
  const _Rolling({
    required this.count,
    required this.total,
    required this.rest,
    required this.style,
    required this.scaler,
    required super.child,
  });

  final Animation<double> count;
  final int total;
  final String rest;
  final TextStyle style;
  final TextScaler scaler;

  @override
  RenderRollingNumber createRenderObject(BuildContext context) =>
      RenderRollingNumber(count)..setWords(total, rest, style, scaler);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderRollingNumber renderObject,
  ) => renderObject.setWords(total, rest, style, scaler);
}

class RenderRollingNumber extends RenderProxyBox {
  RenderRollingNumber(this._count);

  final Animation<double> _count;
  final TextPainter _painter = TextPainter(textDirection: TextDirection.ltr);

  int _total = 0;
  String _rest = '';
  TextStyle _style = const TextStyle();

  void setWords(int total, String rest, TextStyle style, TextScaler scaler) {
    if (total != _total ||
        rest != _rest ||
        style != _style ||
        scaler != _painter.textScaler) {
      _total = total;
      _rest = rest;
      _style = style;
      _painter.textScaler = scaler;
      markNeedsPaint();
    }
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _count.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _count.removeListener(markNeedsPaint);
    super.detach();
  }

  // A number that counts paints itself again and nothing around it.
  @override
  bool get isRepaintBoundary => true;

  /// What it says now.
  String get wordsNow {
    final share = Curves.easeOutQuart.transform(_count.value);
    return '${RollingNumber.written((_total * share).round())}$_rest';
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_count.value >= 1) {
      super.paint(context, offset);
      return;
    }
    _painter
      ..text = TextSpan(text: wordsNow, style: _style)
      ..layout(maxWidth: size.width)
      ..paint(context.canvas, offset);
  }

  @override
  void dispose() {
    _painter.dispose();
    super.dispose();
  }
}
