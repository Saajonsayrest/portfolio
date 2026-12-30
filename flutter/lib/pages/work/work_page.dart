import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../content/copy.dart';
import '../../content/work_filter.dart';
import '../../design/breakpoints.dart';
import '../../design/motion.dart';
import '../../design/typography.dart';
import '../../shell/page_scaffold.dart';
import '../../showcase/xray.dart';
import '../../showcase/xray_labels.dart';
import '../../widgets/responsive.dart';
import '../home/work_section.dart';
import '../shared/page_header.dart';
import 'filter_track.dart';
import 'play_table.dart';

/// `/work/`: every project on a large block in its own colour that comes alive with the scroll,
/// filter chips that live in the address (`?f=media`), and the Google Play listings as a list.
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
          gap: layout.isShort ? 16 : (layout.isCompact ? 20 : 28),
          xray: Xray.workHeader,
          below: _Filters(term: term),
        ),
        XrayLabel(
          entry: Xray.workTiles,
          child: _Blocks(term: term),
        ),
        const PlayTable(),
      ],
    );
  }
}

/// The filter chips.
class _Filters extends StatelessWidget {
  const _Filters({required this.term});

  final String term;

  @override
  Widget build(BuildContext context) => FilterTrack(
    labels: <String>[for (final (label, _) in WorkCopy.filters) label],
    selected: WorkCopy.filters.indexWhere((filter) => filter.$2 == term),
    // `go` rather than `push`, so the chips do not pile pages up in the history.
    onSelect: (i) => context.go(workPathFor(WorkCopy.filters[i].$2)),
  );
}

/// The blocks of the chosen filter. On a change the new ones fade in, in the place of the old ones.
class _Blocks extends StatelessWidget {
  const _Blocks({required this.term});

  final String term;

  @override
  Widget build(BuildContext context) {
    final shown = workBlocks(term);
    return AnimatedSwitcher(
      duration: Motion.reduced(context) ? Motion.fast : Motion.slow,
      // The old ones go at once, so two colours never mix and nothing lies over the list below.
      layoutBuilder: (current, _) => current ?? const SizedBox.shrink(),
      child: KeyedSubtree(
        key: ValueKey<String>('work-$term'),
        child: shown.isEmpty
            ? SiteContainer(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Text(WorkCopy.emptyFilter, style: context.type.lede),
                ),
              )
            : ProjectBlocks(projects: shown),
      ),
    );
  }
}
