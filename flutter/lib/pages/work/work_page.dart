import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../content/copy.dart';
import '../../content/profile.dart';
import '../../content/work_filter.dart';
import '../../design/breakpoints.dart';
import '../../design/ground.dart';
import '../../design/motion.dart';
import '../../design/typography.dart';
import '../../shell/page_scaffold.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/project_tile.dart';
import '../../widgets/reveal.dart';
import '../../widgets/section.dart';
import '../shared/page_header.dart';
import 'filter_track.dart';
import 'play_table.dart';

/// `/work/`: every project as a large tile in its own colour, filter chips that live in the
/// address (`?f=media`), and the seven Google Play listings as a list.
class WorkPage extends StatelessWidget {
  const WorkPage({this.filter, super.key});

  /// The `?f=` value of the address, or null.
  final String? filter;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final term = filterTerm(filter);
    return PageScaffold(
      children: <Widget>[
        PageHeader(
          title: WorkCopy.title,
          lede: WorkCopy.lede,
          gap: layout.isShort ? 16 : (layout.isCompact ? 24 : 48),
          xray: Xray.workHeader,
          below: _Filters(term: term),
        ),
        Section(
          padTop: false,
          xray: Xray.workTiles,
          child: _Tiles(term: term),
        ),
        const PlayTable(),
      ],
    );
  }
}

/// The chips, and how many projects the chosen one shows.
class _Filters extends StatelessWidget {
  const _Filters({required this.term});

  final String term;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final chips = FilterTrack(
      labels: <String>[for (final (label, _) in WorkCopy.filters) label],
      selected: WorkCopy.filters.indexWhere((filter) => filter.$2 == term),
      // `go` rather than `push`, so the chips do not pile pages up in the history.
      onSelect: (i) => context.go(workPathFor(WorkCopy.filters[i].$2)),
    );
    // A screen reader says the new number after a filter changes.
    final count = Semantics(
      container: true,
      liveRegion: true,
      child: Text(
        WorkCopy.count(filterProjects(term).length),
        style: context.type.body.copyWith(height: 1.2),
      ),
    );
    if (layout.isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[chips, const SizedBox(height: 20), count],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: chips,
          ),
        ),
        const SizedBox(width: 24),
        count,
      ],
    );
  }
}

/// How many tiles stand in each row for [count] projects, from the top. A tile alone in its row
/// is a wide one. No result ever ends with an empty place beside a tile.
List<int> tileRows(int count) => switch (count) {
  <= 0 => const <int>[],
  1 => const <int>[1],
  2 => const <int>[2],
  // Wide, two, wide, two. A single one that would be left over makes the first row a pair.
  _ =>
    count % 3 == 2
        ? <int>[2, ...tileRows(count - 2)]
        : <int>[1, 2, if (count > 3) ...tileRows(count - 3)],
};

/// The tiles of the chosen filter. On a change the old ones fade out, then the new ones fade in,
/// while the section eases to its new height and the list under it follows.
class _Tiles extends StatefulWidget {
  const _Tiles({required this.term});

  final String term;

  @override
  State<_Tiles> createState() => _TilesState();
}

class _TilesState extends State<_Tiles> {
  /// The tiles do not fill the window, so the top bar must not take their colours. They report to
  /// this tracker, which nobody listens to.
  final GroundTracker _own = GroundTracker();

  /// The first set comes in as the page scrolls. After a filter change the fade does that work.
  bool _changed = false;

  @override
  void didUpdateWidget(_Tiles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.term != widget.term) {
      _changed = true;
    }
  }

  @override
  void dispose() {
    _own.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = Motion.reduced(context);
    final shown = filterProjects(widget.term);

    return GroundScope(
      tracker: _own,
      child: AnimatedSize(
        duration: reduced ? Duration.zero : Motion.slow,
        // Waits until the old tiles are gone, so the list under them never slides over them.
        curve: const Interval(0.3, 1, curve: Motion.standard),
        alignment: Alignment.topCenter,
        // The shadows and the focus ring reach over the edge.
        clipBehavior: Clip.none,
        child: AnimatedSwitcher(
          duration: reduced ? Motion.fast : Motion.slow,
          // The old tiles are gone before the new ones begin, so two colours never mix.
          switchInCurve: const Interval(0.35, 1, curve: Curves.easeOut),
          switchOutCurve: const Interval(0.65, 1, curve: Curves.easeIn),
          layoutBuilder: (current, previous) => Stack(
            alignment: Alignment.topCenter,
            clipBehavior: Clip.none,
            children: <Widget>[
              // Out of the way of the height: only the new set decides it.
              for (final old in previous)
                Positioned(left: 0, right: 0, top: 0, child: old),
              ?current,
            ],
          ),
          child: KeyedSubtree(
            key: ValueKey<String>('work-tiles-${widget.term}'),
            child: shown.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: Text(WorkCopy.emptyFilter, style: context.type.lede),
                  )
                : _Rows(projects: shown, reveal: !_changed),
          ),
        ),
      ),
    );
  }
}

class _Rows extends StatelessWidget {
  const _Rows({required this.projects, required this.reveal});

  final List<Project> projects;
  final bool reveal;

  @override
  Widget build(BuildContext context) {
    final layout = context.layout;
    final width = layout.contentWidth;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    // Two tiles in a row from the width of an upright tablet. Under it, and with large text,
    // every tile has its own row.
    final pairs = !layout.isCompact && width >= 660 && scale <= 1.3;
    final gap = layout.isCompact ? 16.0 : (layout.isWide ? 24.0 : 20.0);
    // A tile alone in its row puts the words beside the phones as soon as both fit.
    final beside = width / math.max(1, scale) >= (layout.isShort ? 480 : 560);

    Widget tile(
      Project project, {
      required double width,
      bool beside = false,
      double minHeight = 0,
      int place = 0,
    }) {
      final tile = ProjectTile(
        project: project,
        width: width,
        beside: beside,
        short: layout.isShort,
        minHeight: minHeight,
      );
      return reveal ? Reveal(delay: Motion.stagger * place, child: tile) : tile;
    }

    Widget pair(List<Project> two) {
      final half = (width - gap) / 2;
      final height = two
          .map(
            (project) => ProjectTile.heightFor(
              context,
              project,
              width: half,
              short: layout.isShort,
            ),
          )
          .reduce(math.max);
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          for (final (i, project) in two.indexed) ...<Widget>[
            if (i > 0) SizedBox(width: gap),
            SizedBox(
              width: half,
              child: tile(project, width: half, minHeight: height, place: i),
            ),
          ],
        ],
      );
    }

    final rows = pairs
        ? tileRows(projects.length)
        : List<int>.filled(projects.length, 1);
    final children = <Widget>[];
    var next = 0;
    for (final inRow in rows) {
      if (next > 0) {
        children.add(SizedBox(height: gap));
      }
      children.add(
        inRow == 1
            ? tile(projects[next], width: width, beside: beside)
            : pair(projects.sublist(next, next + inRow)),
      );
      next += inRow;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }
}
