import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'
    show RenderAbstractViewport, ScrollCacheExtent;

import '../design/motion.dart';
import 'footer.dart';
import 'glide.dart';
import 'scroll_memory.dart';

/// The scrolling frame every page sits in: the page's sections, then the footer pinned to the
/// bottom edge on short pages.
///
/// The first section starts at the very top of the window, behind the top bar, so its colour
/// reaches the edge. It leaves `SiteLayout.topBarClearance` above its own words.
///
/// It starts at the place the shell hands it: the top for a new page, the old place when the
/// visitor came back with the browser's Back button (see [ScrollMemory]).
class PageScaffold extends StatefulWidget {
  const PageScaffold({required this.children, super.key});

  final List<Widget> children;

  @override
  State<PageScaffold> createState() => _PageScaffoldState();
}

class _PageScaffoldState extends State<PageScaffold> {
  late final ScrollMemory? _memory = ScrollMemoryScope.maybeOf(context);
  late final GlideController _controller = GlideController(
    initialScrollOffset: _memory?.takeStartOffset() ?? 0,
  );

  /// How far outside the window the page is built. It starts with what Flutter does by itself. A
  /// section that is first built while a finger moves the page costs several frames at once, and the
  /// page jerks. So the rest is built while the page stands still, a step at a time.
  double _ahead = RenderAbstractViewport.defaultCacheExtent;
  double? _seenAt;
  Timer? _next;

  static const double _step = 500;
  static const Duration _pause = Duration(milliseconds: 120);

  /// After the page has come out of its colour, and after the page has moved.
  static const Duration _rest = Duration(milliseconds: 700);

  @override
  void initState() {
    super.initState();
    _memory?.attach(_controller);
    _next = Timer(_rest, _buildAhead);
  }

  void _buildAhead() {
    final position = _controller.hasClients ? _controller.position : null;
    // Not under another page, and not in the middle of a scroll.
    if (position == null ||
        position.pixels != _seenAt ||
        position.isScrollingNotifier.value ||
        !TickerMode.valuesOf(context).enabled) {
      _seenAt = position?.pixels;
      _next = Timer(_rest, _buildAhead);
      return;
    }
    if (_ahead > position.maxScrollExtent) {
      // Everything is built, in both directions.
      return;
    }
    setState(() => _ahead += _step);
    _next = Timer(_pause, _buildAhead);
  }

  @override
  void dispose() {
    _next?.cancel();
    _memory?.detach(_controller);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerSignal: (event) =>
          _controller.note(event, still: Motion.reduced(context)),
      child: CustomScrollView(
        controller: _controller,
        scrollCacheExtent: ScrollCacheExtent.pixels(_ahead),
        slivers: <Widget>[
          SliverList(delegate: SliverChildListDelegate(widget.children)),
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Align(alignment: Alignment.bottomCenter, child: Footer()),
          ),
        ],
      ),
    );
  }
}
