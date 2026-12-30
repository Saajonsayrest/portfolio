import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../content/copy.dart';
import '../content/palette.dart';
import '../content/site.dart';
import '../design/ground.dart';
import '../design/motion.dart';
import '../design/tokens.dart';
import '../motion/frame_watch.dart';
import '../platform/dom.dart';
import '../platform/quiet_semantics.dart';
import '../showcase/theme_reveal.dart';
import '../showcase/xray.dart';
import 'bars.dart';
import 'bottom_bar.dart';
import 'command_palette.dart';
import 'scroll_memory.dart';
import 'scroll_way.dart';
import 'top_bar.dart';

/// Wraps every page: the page itself inside a page-level [SelectionArea], the floating top bar over
/// it, the bar with the pages at the bottom of a phone, the command palette (Cmd or Ctrl and K) and
/// the x-ray layer.
class SiteShell extends StatefulWidget {
  const SiteShell({required this.location, required this.child, super.key});

  /// Router location such as `/work` or `/work/wipray`.
  final String location;
  final Widget child;

  @override
  State<SiteShell> createState() => _SiteShellState();
}

class _SiteShellState extends State<SiteShell> {
  final ValueNotifier<bool> _paletteOpen = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _toast = ValueNotifier<String?>(null);
  final XrayController _xray = XrayController();
  Timer? _toastTimer;

  /// How far down the page is scrolled.
  double _offset = 0;

  /// The same as a share of the page. The line in the border of the name shows it.
  final ScrollWay _progress = ScrollWay();

  /// Whether the bar at the bottom has stepped back, and where the page last turned round.
  final ValueNotifier<bool> _back = ValueNotifier<bool>(false);
  double _turn = 0;

  final FrameWatch _frames = FrameWatch();

  /// The blocks of colour under the two bars.
  final BarGround _ground = BarGround();

  /// How long a bar takes to blend to the colour [_ground] found last.
  Duration _blend = Duration.zero;

  /// When the page last moved under the bar, and when the theme was last switched.
  Duration _movedAt = Duration.zero;
  Duration? _themeAt;
  SiteColors? _colours;

  late BarPlaces _places;

  /// The text selection area's own focus. Left alone it is a stop in the Tab order that shows
  /// nothing. A click still gives it the focus, so Ctrl or Cmd and C copies the selection.
  final FocusNode _selectionFocus = FocusNode(
    debugLabel: 'Page text selection',
    skipTraversal: true,
  );

  /// A zero size stop in front of the top bar. The keyboard focus rests here on a new page, so
  /// the first Tab goes to the top bar. Resting on the navigator's own focus node instead would
  /// put the first Tab after the top bar, on the page.
  final FocusNode _pageStart = FocusNode(
    debugLabel: 'Page start',
    skipTraversal: true,
  );

  /// What had the keyboard focus before the palette opened, so Escape can give it back.
  FocusNode? _returnFocus;

  /// Where each page was scrolled to, and the scroll view of the page on screen.
  final ScrollMemory _memory = ScrollMemory();

  /// Scroll keys while the focus is on the top bar or at the start of the page, not inside the
  /// page. Without it Space and Page Down did nothing until something in the page had the focus.
  late final PageScrollAction _scrollAction = PageScrollAction(
    memory: _memory,
    enabled: () => !_paletteOpen.value,
  );

  void Function()? _stopListeningToHistory;

  static Duration get _now =>
      SchedulerBinding.instance.currentSystemFrameTimeStamp;

  @override
  void initState() {
    super.initState();
    if (kCommandPalette) {
      HardwareKeyboard.instance.addHandler(_onKey);
    }
    // Before the bars listen, so they are built with the right [_blend].
    _ground.addListener(_onGround);
    _ground.foot.addListener(_onGround);
    _ground.edge.addListener(_paintBrowser);
    FocusManager.instance.addListener(_onFocusMoved);
    _stopListeningToHistory = onBrowserHistoryMove(_memory.markHistoryMove);
    _frames.start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _focusPageStart());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A new window size, text size or keyboard.
    _places = BarPlaces.of(context);
    final height = MediaQuery.sizeOf(context).height;
    _ground
      ..top = _places.topGap
      ..bottom = _places.topEdge
      ..footSpan = _places.bottomHeight == 0
          ? null
          : (height - _places.bottomEdge, height - _places.bottomGap);
    _lookAtGround();

    final colours = context.colors;
    if (colours != _colours) {
      if (_colours != null) {
        // The reveal circle shows the new theme at once, so the bar must not blend to it.
        _themeAt = _now;
        _blend = Duration.zero;
      }
      _colours = colours;
      // After the switch itself, which gives the browser's bar the plain colour of the theme.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _paintBrowser();
        }
      });
    }
  }

  @override
  void didUpdateWidget(SiteShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.location != widget.location) {
      // The old page keeps its place for the Back button. The new page starts at the top, or at
      // its old place when the visitor came back to it through the browser history.
      _memory.leave(oldWidget.location, _offset);
      _offset = _memory.arrive(widget.location);
      _turn = _offset;
      _back.value = false;
      _progress.reset();
      // The new page, not the old button, gets the keyboard.
      _returnFocus = null;
      _lookAtGround();
      WidgetsBinding.instance.addPostFrameCallback((_) => _focusPageStart());
    }
  }

  void _focusPageStart() {
    if (mounted && !_paletteOpen.value && _pageStart.canRequestFocus) {
      _pageStart.requestFocus();
    }
  }

  @override
  void dispose() {
    if (kCommandPalette) {
      HardwareKeyboard.instance.removeHandler(_onKey);
    }
    FocusManager.instance.removeListener(_onFocusMoved);
    _stopListeningToHistory?.call();
    _frames.stop();
    _toastTimer?.cancel();
    _progress.dispose();
    _back.dispose();
    _selectionFocus.dispose();
    _pageStart.dispose();
    _paletteOpen.dispose();
    _toast.dispose();
    _xray.dispose();
    _ground.dispose();
    super.dispose();
  }

  // The colour of the top bar.

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _offset = notification.metrics.pixels;
      if (notification is ScrollUpdateNotification) {
        holdSemantics();
        _frames.scrolled();
        _follow(notification.metrics);
      }
      // Pulled down past its top, as an iPhone allows, the page leaves the bar for a moment. The
      // bar keeps its colour until the page is back.
      if (_offset >= 0) {
        _lookAtGround();
      }
    }
    return false;
  }

  /// The page got longer or shorter, for example when a picture or an answer opened.
  bool _onMetrics(ScrollMetricsNotification notification) {
    if (notification.depth == 0) {
      _lookAtGround();
    }
    return false;
  }

  /// What the two bars show of the way down the page.
  void _follow(ScrollMetrics page) {
    final end = page.maxScrollExtent;
    final at = page.pixels;
    _progress.follow(page, still: Motion.reduced(context));

    // The bar with the pages steps back while the visitor reads on, and comes forward again as soon
    // as the page goes up, at the top and at the end.
    if (at < 120 || at > end - 40 || Motion.reduced(context)) {
      _turn = at;
      _back.value = false;
    } else if (_back.value) {
      _turn = math.max(_turn, at);
      if (_turn - at > 16) {
        _turn = at;
        _back.value = false;
      }
    } else {
      _turn = math.min(_turn, at);
      if (at - _turn > 40) {
        _turn = at;
        _back.value = true;
      }
    }
  }

  void _lookAtGround() {
    _movedAt = _now;
    _ground.schedule();
  }

  /// Runs before the bar is built with the new colour.
  void _onGround() {
    final themeAt = _themeAt;
    if (!_ground.hasLooked ||
        (themeAt != null &&
            _now - themeAt < const Duration(milliseconds: 100))) {
      _blend = Duration.zero;
    } else if (_now - _movedAt < const Duration(milliseconds: 100)) {
      _blend = kBarBlend;
    } else {
      // Nothing moved, so the block under the bar has changed its own colour, as the hero does for
      // each app. The bar takes as long as the block, and the two stay one.
      _blend = const Duration(milliseconds: 420);
    }
  }

  /// Safari and Chrome on a phone draw their own bar in the colour at the very top of the window.
  void _paintBrowser() {
    final colour = _ground.edge.value ?? _colours!.bg;
    paintBrowserBar(colour.toARGB32() & 0xFFFFFF);
  }

  // The keyboard and the two bars.

  /// The browser of a page scrolls a control into the window when Tab reaches it, but only just, so
  /// it could end up under a bar. This moves the page on until the control is clear of both.
  void _onFocusMoved() {
    final node = FocusManager.instance.primaryFocus;
    if (node == null ||
        FocusManager.instance.highlightMode != FocusHighlightMode.traditional ||
        !node.ancestors.contains(_selectionFocus)) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final position = _memory.page?.hasClients ?? false
          ? _memory.page!.position
          : null;
      if (!mounted || position == null || node.context == null) {
        return;
      }
      // Room for the focus ring and a little air.
      const air = 12.0;
      final top = _places.topEdge + air;
      final bottom =
          MediaQuery.sizeOf(context).height - _places.bottomEdge - air;
      final box = node.rect;
      final double by;
      if (box.top < top || box.height > bottom - top) {
        by = box.top - top;
      } else if (box.bottom > bottom) {
        by = box.bottom - bottom;
      } else {
        return;
      }
      position.jumpTo(
        (position.pixels + by).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
    });
  }

  /// A link in a bar to the page that is already open scrolls it to the top, as the tabs of an app
  /// do.
  void _onFollow(String href) {
    final path = href.length > 1 && href.endsWith('/')
        ? href.substring(0, href.length - 1)
        : href;
    final location = widget.location;
    final open = location.length > 1 && location.endsWith('/')
        ? location.substring(0, location.length - 1)
        : location;
    final page = _memory.page;
    if (path != open || page == null || !page.hasClients) {
      return;
    }
    if (Motion.reduced(context)) {
      page.jumpTo(0);
    } else {
      unawaited(
        page.animateTo(0, duration: Motion.slow, curve: Motion.standard),
      );
    }
  }

  // The command palette.

  /// Cmd or Ctrl and K opens the palette, and the same keys close it. This listens to the
  /// keyboard directly, so it works wherever the focus is, even when nothing has it.
  bool _onKey(KeyEvent event) {
    if (event is! KeyDownEvent || event.logicalKey != LogicalKeyboardKey.keyK) {
      return false;
    }
    final keys = HardwareKeyboard.instance;
    if (!(keys.isMetaPressed || keys.isControlPressed) || keys.isAltPressed) {
      return false;
    }
    if (_paletteOpen.value) {
      _dismissPalette();
    } else {
      _openPalette();
    }
    return true;
  }

  void _openPalette() {
    if (_paletteOpen.value) {
      return;
    }
    _returnFocus = FocusManager.instance.primaryFocus;
    _paletteOpen.value = true;
  }

  /// Escape, or a click on the dark area: close it and give the focus back.
  void _dismissPalette() {
    _paletteOpen.value = false;
    _restoreFocus();
  }

  void _restoreFocus() {
    final node = _returnFocus;
    _returnFocus = null;
    if (node == null) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && node.context != null && node.canRequestFocus) {
        node.requestFocus();
      }
    });
  }

  void _showToast(String text) {
    _toast.value = text;
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(seconds: 2), () => _toast.value = null);
  }

  void _runEntry(PaletteEntry entry) {
    _paletteOpen.value = false;
    switch (entry.id) {
      case PaletteActionId.copyEmail:
        unawaited(Clipboard.setData(ClipboardData(text: site.email)));
        _showToast(PaletteCopy.copied);
        _restoreFocus();
      case PaletteActionId.xray:
        _xray.toggle();
        _restoreFocus();
      case PaletteActionId.switchTheme:
        unawaited(_switchThemeAfterClose());
      case PaletteActionId.downloadCv:
        unawaited(paletteLauncher(Uri.base.resolve(site.cvFile)));
        _restoreFocus();
      default:
        // A page, a project, or Start a project. The new page takes the focus.
        _returnFocus = null;
        final path = entry.path;
        if (path != null) {
          GoRouter.of(context).go(path);
        }
    }
  }

  /// The palette has to be gone before the picture of the old theme is taken, or the picture
  /// would show it.
  Future<void> _switchThemeAfterClose() async {
    await Future<void>.delayed(Motion.fast);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) {
      await ThemeReveal.switchTheme(context);
    }
    _restoreFocus();
  }

  @override
  Widget build(BuildContext context) {
    final page = NotificationListener<ScrollMetricsNotification>(
      onNotification: _onMetrics,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: SelectionArea(focusNode: _selectionFocus, child: widget.child),
      ),
    );

    return XrayScope(
      controller: _xray,
      child: ScrollMemoryScope(
        memory: _memory,
        child: GroundScope(
          tracker: _ground,
          child: Actions(
            actions: <Type, Action<Intent>>{ScrollIntent: _scrollAction},
            // Material gives every Text below it the theme's default text style, so no stray
            // underline.
            child: Material(
              color: context.colors.bg,
              child: _layers(context, page),
            ),
          ),
        ),
      ),
    );
  }

  /// One layer of the shell. It is out of reach for the keyboard and a screen reader while the
  /// palette is open: a scope that already has a focused child refuses the palette's own autofocus.
  Widget _behindPalette({required double order, required Widget child}) {
    return ValueListenableBuilder<bool>(
      valueListenable: _paletteOpen,
      builder: (context, open, child) => ExcludeFocus(
        excluding: open,
        child: ExcludeSemantics(excluding: open, child: child),
      ),
      // The Tab order and the reading order are the top bar, the page, the bottom bar. Without
      // this the page's own focus group sorts first (its box starts at the left edge) and the top
      // bar came last, after the whole page and the footer (keyboard_test.dart).
      child: FocusTraversalOrder(
        order: NumericFocusOrder(order),
        child: Semantics(
          container: true,
          explicitChildNodes: true,
          sortKey: OrdinalSortKey(order),
          // A hover or a sliding marker in a bar then repaints that bar only.
          child: RepaintBoundary(child: child),
        ),
      ),
    );
  }

  Widget _layers(BuildContext context, Widget page) {
    final places = _places;
    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Stack(
        children: <Widget>[
          Positioned(
            left: 0,
            top: 0,
            width: 0,
            height: 0,
            child: ValueListenableBuilder<bool>(
              valueListenable: _paletteOpen,
              builder: (context, open, child) =>
                  ExcludeFocus(excluding: open, child: child!),
              child: FocusTraversalOrder(
                order: const NumericFocusOrder(-1),
                child: Focus(
                  focusNode: _pageStart,
                  child: const SizedBox.shrink(),
                ),
              ),
            ),
          ),
          Positioned.fill(child: _behindPalette(order: 1, child: page)),
          Positioned(
            top: places.topGap,
            left: 0,
            right: 0,
            child: _behindPalette(
              order: 0,
              child: ValueListenableBuilder<Color?>(
                valueListenable: _ground,
                builder: (context, ground, _) => TopBar(
                  location: widget.location,
                  ground: ground,
                  blend: _blend,
                  progress: _progress,
                  onSearch: kCommandPalette && !isTouchPlatform
                      ? _openPalette
                      : null,
                  onFollow: _onFollow,
                ),
              ),
            ),
          ),
          if (places.bottomHeight > 0)
            Positioned(
              bottom: places.bottomGap,
              left: 0,
              right: 0,
              child: _behindPalette(
                order: 2,
                child: ValueListenableBuilder<bool>(
                  valueListenable: _back,
                  builder: (context, back, child) => AnimatedScale(
                    scale: back ? 0.88 : 1,
                    alignment: Alignment.bottomCenter,
                    duration: Motion.reduced(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 320),
                    curve: Motion.standard,
                    child: child,
                  ),
                  // Only moved, never drawn again for it.
                  child: RepaintBoundary(
                    child: ValueListenableBuilder<Color?>(
                      valueListenable: _ground.foot,
                      builder: (context, ground, _) => BottomBar(
                        location: widget.location,
                        ground: ground,
                        blend: _blend,
                        onFollow: _onFollow,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (kXray)
            Positioned(
              right: 12,
              bottom: places.bottomEdge + 12,
              child: ValueListenableBuilder<bool>(
                valueListenable: _xray,
                builder: (context, on, _) =>
                    on ? const XrayFrameTime() : const SizedBox.shrink(),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: places.bottomEdge + (places.bottomEdge == 0 ? 32 : 14),
            child: IgnorePointer(
              child: Center(
                heightFactor: 1,
                child: ValueListenableBuilder<String?>(
                  valueListenable: _toast,
                  builder: (context, text, _) => AnimatedSwitcher(
                    duration: Motion.reduced(context)
                        ? Duration.zero
                        : Motion.base,
                    child: text == null
                        ? const SizedBox.shrink()
                        : PaletteToast(key: ValueKey<String>(text), text: text),
                  ),
                ),
              ),
            ),
          ),
          if (kCommandPalette)
            Positioned.fill(
              child: ValueListenableBuilder<bool>(
                valueListenable: _paletteOpen,
                builder: (context, open, _) => AnimatedSwitcher(
                  duration: Motion.reduced(context)
                      ? Duration.zero
                      : Motion.fast,
                  child: open
                      ? CommandPalette(
                          key: const ValueKey<String>('palette'),
                          onClose: _dismissPalette,
                          onRun: _runEntry,
                        )
                      : const SizedBox.shrink(
                          key: ValueKey<String>('no-palette'),
                        ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
