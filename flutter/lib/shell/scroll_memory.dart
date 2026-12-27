import 'package:flutter/widgets.dart';

/// Where each page was scrolled to, so the browser's Back and Forward buttons put the visitor
/// back where they were (plan/02-design.md, interaction rule 6).
///
/// A click on a link always opens a page at the top. Only a move through the browser history
/// restores the old place. The shell tells this object which of the two it was.
///
/// It also knows the scroll view of the page on screen, so the shell can scroll it from the
/// keyboard while the focus is on the top bar and not inside the page.
class ScrollMemory {
  final Map<String, double> _offsets = <String, double>{};
  bool _historyMove = false;
  double _startOffset = 0;
  ScrollController? _page;

  /// The visitor used Back or Forward. It counts for the next page change only: the flag is
  /// cleared once the next frame has been built, which is when the router shows the page it
  /// moved to. A move that changes nothing (the same page) must not leave it set for a later click.
  void markHistoryMove() {
    _historyMove = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _historyMove = false);
    WidgetsBinding.instance.scheduleFrame();
  }

  /// A page is being left, [offset] pixels down.
  void leave(String path, double offset) {
    _offsets[path] = offset;
  }

  /// A page opens. Returns how far down it starts: its old place after a history move,
  /// otherwise the top.
  double arrive(String path) {
    _startOffset = _historyMove ? (_offsets[path] ?? 0) : 0;
    return _startOffset;
  }

  /// Handed to the first scroll view built after [arrive], once.
  double takeStartOffset() {
    final offset = _startOffset;
    _startOffset = 0;
    return offset;
  }

  /// The scroll view of the page on screen. A page that is fading out has its own, which is
  /// never the one registered here.
  ScrollController? get page => _page;

  /// A page's scroll view starts, and is now the one on screen.
  void attach(ScrollController controller) {
    _page = controller;
  }

  /// A page's scroll view ends. Does nothing if a newer page has taken over already.
  void detach(ScrollController controller) {
    if (identical(_page, controller)) {
      _page = null;
    }
  }
}

/// Gives the pages below the shell their [ScrollMemory].
class ScrollMemoryScope extends InheritedWidget {
  const ScrollMemoryScope({
    required this.memory,
    required super.child,
    super.key,
  });

  final ScrollMemory memory;

  /// Null outside the shell, for example when a test builds one page alone.
  static ScrollMemory? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ScrollMemoryScope>()?.memory;

  @override
  bool updateShouldNotify(ScrollMemoryScope oldWidget) =>
      !identical(oldWidget.memory, memory);
}

/// Scrolls the page when a scroll key (arrows, Page Up, Page Down, Space) is pressed while the
/// focus is outside the page's own scroll view, on the top bar or at the start of the page.
/// Inside the page the scroll view handles those keys itself and never reaches this.
class PageScrollAction extends Action<ScrollIntent> {
  PageScrollAction({required this.memory, required this.enabled});

  final ScrollMemory memory;

  /// False while the menu or the palette is open: the page is behind them.
  final bool Function() enabled;

  @override
  bool isEnabled(ScrollIntent intent) {
    final controller = memory.page;
    return enabled() && controller != null && controller.hasClients;
  }

  @override
  void invoke(ScrollIntent intent) {
    final position = memory.page!.position;
    final step = switch (intent.type) {
      ScrollIncrementType.line => 50.0,
      ScrollIncrementType.page => 0.8 * position.viewportDimension,
    };
    final delta = switch (intent.direction) {
      AxisDirection.down => step,
      AxisDirection.up => -step,
      AxisDirection.left || AxisDirection.right => 0.0,
    };
    if (delta == 0) {
      return;
    }
    position.moveTo(
      (position.pixels + delta).clamp(
        position.minScrollExtent,
        position.maxScrollExtent,
      ),
      duration: const Duration(milliseconds: 100),
      curve: Curves.easeInOut,
    );
  }
}
