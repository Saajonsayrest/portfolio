import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../content/copy.dart';
import '../content/palette.dart';
import '../design/breakpoints.dart';
import '../design/shape.dart';
import '../design/tokens.dart';
import '../design/typography.dart';
import '../widgets/glass.dart';
import '../widgets/glass_drop.dart';
import '../widgets/icons.dart';
import '../widgets/pressable.dart';

/// The one switch for the command palette. Set it to `false` and neither the shortcut nor the
/// button in the top bar does anything (plan/06-tasks.md, phase 6).
const bool kCommandPalette = true;

/// A phone or a tablet. The palette is for a keyboard, so these get no button for it.
bool get isTouchPlatform => switch (defaultTargetPlatform) {
  TargetPlatform.android ||
  TargetPlatform.iOS ||
  TargetPlatform.fuchsia => true,
  _ => false,
};

/// `⌘K` on Apple systems and `Ctrl K` elsewhere. Only for the label of the shortcut.
String get paletteShortcut => switch (defaultTargetPlatform) {
  TargetPlatform.macOS || TargetPlatform.iOS => '⌘K',
  _ => 'Ctrl K',
};

/// Opens a link outside the app, in a new tab. Tests replace it so nothing really opens.
Future<bool> Function(Uri uri) paletteLauncher = (uri) =>
    launchUrl(uri, webOnlyWindowName: '_blank');

/// Around the rows of the list.
const double _listPadding = 10;

/// The search window: a pane of glass that opens with Cmd or Ctrl and K: a field, a list of pages, projects and
/// actions that narrows as you type, and a line about the keys. Arrow keys move, Enter runs,
/// Escape closes. It does nothing itself. [onRun] gets the chosen entry and [onClose] is called
/// for Escape or a click on the dark area.
class CommandPalette extends StatefulWidget {
  const CommandPalette({
    required this.onClose,
    required this.onRun,
    this.entries,
    super.key,
  });

  final VoidCallback onClose;
  final ValueChanged<PaletteEntry> onRun;

  /// Defaults to every page, project and action.
  final List<PaletteEntry>? entries;

  @override
  State<CommandPalette> createState() => _CommandPaletteState();
}

class _CommandPaletteState extends State<CommandPalette> {
  final TextEditingController _query = TextEditingController();
  final ScrollController _scroll = ScrollController();
  late List<PaletteEntry> _results = searchPalette('', entries: widget.entries);
  int _selected = 0;
  bool _done = false;

  /// Rows are 52 high, and higher with larger text, so no word is cut.
  double get _rowHeight =>
      math.max(52, MediaQuery.textScalerOf(context).scale(17) * 1.6 + 20);

  @override
  void dispose() {
    _query.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    setState(() {
      _results = searchPalette(value, entries: widget.entries);
      _selected = 0;
    });
    if (_scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  void _move(int delta) {
    if (_results.isEmpty) {
      return;
    }
    setState(() => _selected = (_selected + delta) % _results.length);
    _keepSelectionInView();
  }

  void _keepSelectionInView() {
    if (!_scroll.hasClients) {
      return;
    }
    final position = _scroll.position;
    // With the same air above and below the row as the list has at its ends.
    final top = _selected * _rowHeight;
    final bottom = top + _rowHeight + _listPadding * 2;
    if (top < position.pixels) {
      position.jumpTo(top);
    } else if (bottom > position.pixels + position.viewportDimension) {
      position.jumpTo(bottom - position.viewportDimension);
    }
  }

  void _run(PaletteEntry entry) {
    // Enter can arrive by two routes on the web. Only the first one counts.
    if (_done) {
      return;
    }
    _done = true;
    widget.onRun(entry);
  }

  void _runSelected() {
    if (_results.isNotEmpty) {
      _run(_results[_selected]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: PaletteCopy.openLabel,
      child: Stack(
        children: <Widget>[
          Positioned.fill(
            child: ExcludeSemantics(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.onClose,
                child: ColoredBox(
                  // The page goes quiet behind the glass, in the site's own navy.
                  color: SiteColors.ink.withValues(
                    alpha: c.isDark ? 0.6 : 0.18,
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0, -0.5),
            child: Padding(
              // Never under the on-screen keyboard, and never over the edge of a flat window.
              padding: EdgeInsets.fromLTRB(
                16,
                12,
                16,
                12 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: CallbackShortcuts(
                  bindings: <ShortcutActivator, VoidCallback>{
                    const SingleActivator(LogicalKeyboardKey.arrowDown): () =>
                        _move(1),
                    const SingleActivator(LogicalKeyboardKey.arrowUp): () =>
                        _move(-1),
                    const SingleActivator(LogicalKeyboardKey.escape):
                        widget.onClose,
                  },
                  child: _panel(context),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _panel(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    final flat = context.layout.isShort;
    return Glass(
      radius: Corners.tile,
      tint: c.surface,
      words: <Color>[c.text, c.textMuted, c.textFaint],
      cut: GlassCut.window,
      // By day the window is nearly solid white: dark words over a dark page could not be read.
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.surface.withValues(alpha: c.isDark ? 0 : 0.88),
          borderRadius: BorderRadius.circular(Corners.tile),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(
                children: <Widget>[
                  SiteIcon(
                    SiteIconKind.search,
                    size: 22,
                    strokeWidth: 2.2,
                    color: c.text,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: TextField(
                      controller: _query,
                      autofocus: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: TextInputAction.search,
                      cursorColor: c.accent,
                      style: type.body.copyWith(fontSize: 18, height: 1.3),
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        filled: false,
                        contentPadding: EdgeInsets.symmetric(
                          vertical: flat ? 12 : 21,
                        ),
                        hintText: PaletteCopy.placeholder,
                        hintMaxLines: 1,
                        hintStyle: type.body.copyWith(
                          fontSize: 18,
                          height: 1.3,
                          color: c.textFaint,
                        ),
                      ),
                      onChanged: _onChanged,
                      onSubmitted: (_) => _runSelected(),
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, thickness: 1, color: c.line),
            if (_results.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 28,
                ),
                child: Text(PaletteCopy.empty, style: type.small),
              )
            else
              // Seven rows at most, and fewer in a window with little height.
              Flexible(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxHeight:
                        math.min(_results.length, 7) * _rowHeight +
                        _listPadding * 2,
                  ),
                  child: ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(_listPadding),
                    itemExtent: _rowHeight,
                    itemCount: _results.length,
                    itemBuilder: (context, i) => _row(context, i),
                  ),
                ),
              ),
            // Only a reminder, so a flat window gives its room to the list.
            if (!flat) ...<Widget>[
              Divider(height: 1, thickness: 1, color: c.line),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 14,
                ),
                child: Text(
                  PaletteCopy.keysHint,
                  style: type.small.copyWith(fontSize: 13, color: c.textFaint),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Room for the small word at the end of a row.
  static const double _hintWidth = 92;

  Widget _row(BuildContext context, int i) {
    final entry = _results[i];
    final selected = i == _selected;
    final c = context.colors;
    final type = context.type;
    return Pressable(
      minSize: Size(0, _rowHeight),
      focusRadius: Corners.small,
      semanticLabel: '${entry.label}, ${entry.hint}',
      onPressed: () => _run(entry),
      builder: (context, states) {
        final lit = selected || states.active;
        return MouseRegion(
          // Moving the mouse selects. A list that scrolls under a still mouse does not.
          onHover: (_) {
            if (_selected != i) {
              setState(() => _selected = i);
            }
          },
          child: GlassHover(
            // This row is what Enter opens.
            on: lit,
            drop: GlassDrop.on(c, radius: Corners.small),
            child: SizedBox(
              width: double.infinity,
              height: _rowHeight - 4,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                // The name in the middle of the row, and what it is very small at its end. Both
                // ends are equally wide, so the middle is the middle of the row.
                child: Row(
                  children: <Widget>[
                    const SizedBox(width: _hintWidth),
                    Expanded(
                      child: Text(
                        entry.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: type.body.copyWith(
                          color: c.text,
                          fontVariations: const <FontVariation>[
                            FontVariation('wght', 600),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: _hintWidth,
                      child: Text(
                        entry.hint,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.end,
                        style: type.small.copyWith(
                          fontSize: 11,
                          height: 1.2,
                          color: lit ? c.text : c.textFaint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// A short message on a small pill of glass at the bottom of the window, such as "Email copied".
/// Read out by a screen reader when it appears.
class PaletteToast extends StatelessWidget {
  const PaletteToast({required this.text, super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final type = context.type;
    return Semantics(
      liveRegion: true,
      label: text,
      excludeSemantics: true,
      child: Glass(
        tint: c.surface,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          child: Text(
            text,
            style: type.button.copyWith(fontSize: 15, color: c.text),
          ),
        ),
      ),
    );
  }
}
